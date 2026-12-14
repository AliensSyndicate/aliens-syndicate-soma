package com.alienssyndicate.bruci

import android.content.Context
import android.graphics.Bitmap
import android.media.MediaMetadataRetriever
import android.media.MediaCodecInfo
import android.media.MediaCodecList
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.Log
import androidx.annotation.OptIn
import androidx.media3.common.Effect
import androidx.media3.common.MediaItem
import androidx.media3.common.MimeTypes
import androidx.media3.common.util.UnstableApi
import androidx.media3.effect.FrameDropEffect
import androidx.media3.effect.Presentation
import androidx.media3.transformer.Composition
import androidx.media3.transformer.DefaultEncoderFactory
import androidx.media3.transformer.EditedMediaItem
import androidx.media3.transformer.Effects
import androidx.media3.transformer.ExportException
import androidx.media3.transformer.ExportResult
import androidx.media3.transformer.Transformer
import androidx.media3.transformer.VideoEncoderSettings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.UUID

/**
 * Hardware-accelerated local video compressor for Rastro microvideos.
 *
 * Converts raw Full HD (1080x1920 @ 30fps) camera captures into silent
 * 720x1280 @ 15fps H.264 MP4 files with adaptive bitrate (600–1200 kbps)
 * using AndroidX Media3 Transformer off the UI thread.
 */
@OptIn(UnstableApi::class)
object RastroVideoCompressorBridge {
    private const val TAG = "RastroCompressor"
    private const val CHANNEL_NAME = "com.alienssyndicate.bruci/rastro_video_compressor"
    private const val CONTAINER_OVERHEAD_TOLERANCE_BYTES = 45 * 1024
    private const val THUMBNAIL_WIDTH = 360
    private const val THUMBNAIL_HEIGHT = 640
    private const val THUMBNAIL_QUALITY = 80

    private var channel: MethodChannel? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    fun attach(context: Context, messenger: BinaryMessenger) {
        val appContext = context.applicationContext
        val methodChannel = MethodChannel(messenger, CHANNEL_NAME)
        methodChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "compress" -> handleCompress(appContext, call, result)
                "thumbnail" -> handleThumbnail(appContext, call, result)
                else -> result.notImplemented()
            }
        }
        channel = methodChannel
    }

    fun detach(messenger: BinaryMessenger) {
        channel?.setMethodCallHandler(null)
        channel = null
    }

    /** First-frame JPEG of any local video (poster fallback), off the main thread. */
    private fun handleThumbnail(
        context: Context,
        call: MethodCall,
        result: MethodChannel.Result,
    ) {
        val videoPath = call.argument<String>("videoPath")
        if (videoPath.isNullOrBlank() || !File(videoPath).exists()) {
            result.success(null)
            return
        }
        Thread {
            val path = createThumbnail(context, File(videoPath))
            mainHandler.post { result.success(path) }
        }.start()
    }

    private fun handleCompress(
        context: Context,
        call: MethodCall,
        result: MethodChannel.Result,
    ) {
        val inputPath = call.argument<String>("inputPath")
        if (inputPath.isNullOrBlank()) {
            result.error("INVALID_ARGS", "inputPath is required", null)
            return
        }
        val inputFile = File(inputPath)
        if (!inputFile.exists()) {
            result.error("NOT_FOUND", "Input video file does not exist", null)
            return
        }

        val targetWidth = call.argument<Int>("targetWidth") ?: 720
        val targetHeight = call.argument<Int>("targetHeight") ?: 1280
        val targetFps = call.argument<Int>("targetFps") ?: 15
        val targetBitrateBps = call.argument<Int>("targetBitrateBps") ?: 900_000
        val minBitrateBps = call.argument<Int>("minBitrateBps") ?: 600_000
        val maxBitrateBps = call.argument<Int>("maxBitrateBps") ?: 1_200_000
        val targetMaxBytes = call.argument<Int>("targetMaxBytes") ?: (450 * 1024)
        val maxDurationMs = call.argument<Int>("maxDurationMs") ?: 3000

        val clampedBitrate = targetBitrateBps.coerceIn(minBitrateBps, maxBitrateBps)
        val startedAtMs = SystemClock.elapsedRealtime()

        runTranscodePass(
            context = context,
            inputFile = inputFile,
            targetWidth = targetWidth,
            targetHeight = targetHeight,
            targetFps = targetFps,
            bitrateBps = clampedBitrate,
            maxDurationMs = maxDurationMs,
            onSuccess = { outputFile, durationMs ->
                val sizeBytes = outputFile.length().toInt()
                // Adaptive second pass if output exceeded the target ceiling and we have bitrate headroom.
                if (sizeBytes > targetMaxBytes + CONTAINER_OVERHEAD_TOLERANCE_BYTES &&
                    clampedBitrate > minBitrateBps
                ) {
                    val ratio = targetMaxBytes.toDouble() / sizeBytes.toDouble()
                    val retryBitrate = (clampedBitrate * ratio * 0.92)
                        .toInt()
                        .coerceIn(minBitrateBps, clampedBitrate - 50_000)
                    outputFile.delete()
                    runTranscodePass(
                        context = context,
                        inputFile = inputFile,
                        targetWidth = targetWidth,
                        targetHeight = targetHeight,
                        targetFps = targetFps,
                        bitrateBps = retryBitrate,
                        maxDurationMs = maxDurationMs,
                        onSuccess = { secondFile, secondDurationMs ->
                            val elapsedMs = (SystemClock.elapsedRealtime() - startedAtMs).toInt()
                            result.success(
                                mapOf(
                                    "outputPath" to secondFile.absolutePath,
                                    "sizeBytes" to secondFile.length().toInt(),
                                    "durationMs" to secondDurationMs,
                                    "width" to targetWidth,
                                    "height" to targetHeight,
                                    "fps" to targetFps,
                                    "bitrateBps" to retryBitrate,
                                    "processingMs" to elapsedMs,
                                    "hasAudio" to false,
                                    "thumbnailPath" to createThumbnail(context, secondFile),
                                )
                            )
                        },
                        onError = { err ->
                            result.error("COMPRESS_FAILED", err.message, null)
                        },
                    )
                } else {
                    val elapsedMs = (SystemClock.elapsedRealtime() - startedAtMs).toInt()
                    Log.i(
                        TAG,
                        "Compressed Rastro: ${sizeBytes / 1024} KB (${durationMs}ms, ${clampedBitrate / 1000} kbps, ${elapsedMs}ms)",
                    )
                    result.success(
                        mapOf(
                            "outputPath" to outputFile.absolutePath,
                            "sizeBytes" to sizeBytes,
                            "durationMs" to durationMs,
                            "width" to targetWidth,
                            "height" to targetHeight,
                            "fps" to targetFps,
                            "bitrateBps" to clampedBitrate,
                            "processingMs" to elapsedMs,
                            "hasAudio" to false,
                            "thumbnailPath" to createThumbnail(context, outputFile),
                        )
                    )
                }
            },
            onError = { err ->
                result.error("COMPRESS_FAILED", err.message, null)
            },
        )
    }

    private fun runTranscodePass(
        context: Context,
        inputFile: File,
        targetWidth: Int,
        targetHeight: Int,
        targetFps: Int,
        bitrateBps: Int,
        maxDurationMs: Int,
        onSuccess: (File, Int) -> Unit,
        onError: (Throwable) -> Unit,
    ) {
        val outDir = File(context.cacheDir, "rastro_compressed").apply { mkdirs() }
        val outputFile = File(outDir, "rastro_${UUID.randomUUID()}.mp4")

        val mediaItem = MediaItem.Builder()
            .setUri(Uri.fromFile(inputFile))
            .setClippingConfiguration(
                MediaItem.ClippingConfiguration.Builder()
                    .setStartPositionMs(0L)
                    .setEndPositionMs(maxDurationMs.toLong())
                    .build()
            )
            .build()

        val videoEffects: List<Effect> = listOf(
            Presentation.createForWidthAndHeight(
                targetWidth,
                targetHeight,
                Presentation.LAYOUT_SCALE_TO_FIT_WITH_CROP,
            ),
            FrameDropEffect.createDefaultFrameDropEffect(targetFps.toFloat()),
        )

        val editedMediaItem = EditedMediaItem.Builder(mediaItem)
            .setRemoveAudio(true)
            .setEffects(Effects(emptyList(), videoEffects))
            .build()

        val videoSettingsBuilder = VideoEncoderSettings.Builder()
            .setBitrate(bitrateBps)
        if (supportsH264Cbr()) {
            videoSettingsBuilder.setBitrateMode(MediaCodecInfo.EncoderCapabilities.BITRATE_MODE_CBR)
        }
        val encoderFactory = DefaultEncoderFactory.Builder(context)
            .setRequestedVideoEncoderSettings(videoSettingsBuilder.build())
            .setEnableFallback(true)
            .build()

        mainHandler.post {
            try {
                val transformer = Transformer.Builder(context)
                    .setVideoMimeType(MimeTypes.VIDEO_H264)
                    .setEncoderFactory(encoderFactory)
                    .addListener(object : Transformer.Listener {
                        override fun onCompleted(
                            composition: Composition,
                            exportResult: ExportResult,
                        ) {
                            val durationMs = if (exportResult.durationMs > 0) {
                                exportResult.durationMs.toInt()
                            } else {
                                maxDurationMs
                            }
                            onSuccess(outputFile, durationMs)
                        }

                        override fun onError(
                            composition: Composition,
                            exportResult: ExportResult,
                            exportException: ExportException,
                        ) {
                            outputFile.delete()
                            onError(exportException)
                        }
                    })
                    .build()

                transformer.start(editedMediaItem, outputFile.absolutePath)
            } catch (t: Throwable) {
                outputFile.delete()
                onError(t)
            }
        }
    }

    /**
     * First frame of the compressed video as a small JPEG, so the app can show
     * it instantly while the video itself is prepared. Taken from the final
     * file, so it is exactly the frame the video starts on. Returns null when
     * it can not be produced (the video is still valid without it).
     */
    private fun createThumbnail(context: Context, video: File): String? {
        val retriever = MediaMetadataRetriever()
        return try {
            retriever.setDataSource(video.absolutePath)
            val frame = retriever.getFrameAtTime(0L, MediaMetadataRetriever.OPTION_CLOSEST_SYNC)
                ?: return null
            // Fit inside 360x640 keeping the video's own proportions.
            val ratio = minOf(
                THUMBNAIL_WIDTH.toFloat() / frame.width,
                THUMBNAIL_HEIGHT.toFloat() / frame.height,
                1f,
            )
            val scaled = if (ratio < 1f) {
                Bitmap.createScaledBitmap(
                    frame,
                    (frame.width * ratio).toInt().coerceAtLeast(1),
                    (frame.height * ratio).toInt().coerceAtLeast(1),
                    true,
                )
            } else {
                frame
            }
            val outDir = File(context.cacheDir, "rastro_compressed").apply { mkdirs() }
            val out = File(outDir, "rastro_thumb_${UUID.randomUUID()}.jpg")
            out.outputStream().use { scaled.compress(Bitmap.CompressFormat.JPEG, THUMBNAIL_QUALITY, it) }
            if (scaled !== frame) frame.recycle()
            scaled.recycle()
            out.absolutePath
        } catch (t: Throwable) {
            Log.w(TAG, "Thumbnail generation failed", t)
            null
        } finally {
            try { retriever.release() } catch (_: Throwable) {}
        }
    }

    private fun supportsH264Cbr(): Boolean {
        return try {
            val codecs = MediaCodecList(MediaCodecList.REGULAR_CODECS).codecInfos
            val hwEncoder = codecs.firstOrNull { info ->
                info.isEncoder &&
                    !info.name.startsWith("OMX.google.", ignoreCase = true) &&
                    !info.name.startsWith("c2.android.", ignoreCase = true) &&
                    info.supportedTypes.any { it.equals(MimeTypes.VIDEO_H264, ignoreCase = true) }
            } ?: return false
            hwEncoder.getCapabilitiesForType(MimeTypes.VIDEO_H264)
                .encoderCapabilities
                ?.isBitrateModeSupported(MediaCodecInfo.EncoderCapabilities.BITRATE_MODE_CBR) == true
        } catch (_: Throwable) {
            false
        }
    }
}
