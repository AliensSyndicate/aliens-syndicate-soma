import AVFoundation
import CoreMedia
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var rastroCompressorChannel: FlutterMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(
      name: RastroVideoCompressorBridge.channelName,
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      RastroVideoCompressorBridge.handle(call: call, result: result)
    }
    rastroCompressorChannel = channel
  }
}

// MARK: - RastroVideoCompressorBridge

/// Hardware-accelerated local video compressor for Rastro microvideos on iOS.
///
/// Transcodes raw Full HD (1080x1920 @ 30fps) captures into silent 720x1280
/// @ 15fps H.264 MP4 files with adaptive bitrate (600-1200 kbps) using
/// AVFoundation / VideoToolbox on a background dispatch queue.
private enum RastroVideoCompressorBridge {
  static let channelName = "com.alienssyndicate.bruci/rastro_video_compressor"
  private static let containerOverheadToleranceBytes = 45 * 1024
  private static let queue = DispatchQueue(
    label: "com.alienssyndicate.bruci.rastro.compressor",
    qos: .userInitiated
  )

  static func handle(call: FlutterMethodCall, result: @escaping FlutterResult) {
    if call.method == "thumbnail" {
      guard let args = call.arguments as? [String: Any],
            let videoPath = args["videoPath"] as? String,
            FileManager.default.fileExists(atPath: videoPath) else {
        result(nil)
        return
      }
      queue.async {
        let path = createThumbnail(for: URL(fileURLWithPath: videoPath))
        DispatchQueue.main.async { result(path) }
      }
      return
    }
    guard call.method == "compress" else {
      result(FlutterMethodNotImplemented)
      return
    }
    guard let args = call.arguments as? [String: Any],
          let inputPath = args["inputPath"] as? String,
          !inputPath.isEmpty else {
      result(FlutterError(code: "INVALID_ARGS", message: "inputPath is required", details: nil))
      return
    }

    let inputURL = URL(fileURLWithPath: inputPath)
    guard FileManager.default.fileExists(atPath: inputPath) else {
      result(FlutterError(code: "NOT_FOUND", message: "Input video file does not exist", details: nil))
      return
    }

    let targetWidth = (args["targetWidth"] as? Int) ?? 720
    let targetHeight = (args["targetHeight"] as? Int) ?? 1280
    let targetFps = (args["targetFps"] as? Int) ?? 15
    let targetBitrateBps = (args["targetBitrateBps"] as? Int) ?? 900_000
    let minBitrateBps = (args["minBitrateBps"] as? Int) ?? 600_000
    let maxBitrateBps = (args["maxBitrateBps"] as? Int) ?? 1_200_000
    let targetMaxBytes = (args["targetMaxBytes"] as? Int) ?? (450 * 1024)
    let maxDurationMs = (args["maxDurationMs"] as? Int) ?? 3000

    let clampedBitrate = min(max(targetBitrateBps, minBitrateBps), maxBitrateBps)
    let startedAt = CFAbsoluteTimeGetCurrent()

    queue.async {
      do {
        var (outURL, durationMs) = try transcode(
          inputURL: inputURL,
          targetWidth: targetWidth,
          targetHeight: targetHeight,
          targetFps: targetFps,
          bitrateBps: clampedBitrate,
          maxDurationMs: maxDurationMs
        )
        var finalBitrate = clampedBitrate
        var sizeBytes = fileSize(of: outURL)

        if sizeBytes > targetMaxBytes + containerOverheadToleranceBytes,
           clampedBitrate > minBitrateBps {
          let ratio = Double(targetMaxBytes) / Double(max(sizeBytes, 1))
          let retryBitrate = min(
            max(Int(Double(clampedBitrate) * ratio * 0.92), minBitrateBps),
            max(minBitrateBps, clampedBitrate - 50_000)
          )
          try? FileManager.default.removeItem(at: outURL)
          let second = try transcode(
            inputURL: inputURL,
            targetWidth: targetWidth,
            targetHeight: targetHeight,
            targetFps: targetFps,
            bitrateBps: retryBitrate,
            maxDurationMs: maxDurationMs
          )
          outURL = second.0
          durationMs = second.1
          finalBitrate = retryBitrate
          sizeBytes = fileSize(of: outURL)
        }

        let processingMs = Int((CFAbsoluteTimeGetCurrent() - startedAt) * 1000)
        var payload: [String: Any] = [
          "outputPath": outURL.path,
          "sizeBytes": sizeBytes,
          "durationMs": durationMs,
          "width": targetWidth,
          "height": targetHeight,
          "fps": targetFps,
          "bitrateBps": finalBitrate,
          "processingMs": processingMs,
          "hasAudio": false,
        ]
        if let thumbnailPath = createThumbnail(for: outURL) {
          payload["thumbnailPath"] = thumbnailPath
        }
        DispatchQueue.main.async {
          result(payload)
        }
      } catch {
        DispatchQueue.main.async {
          result(FlutterError(code: "COMPRESS_FAILED", message: error.localizedDescription, details: nil))
        }
      }
    }
  }

  private static func transcode(
    inputURL: URL,
    targetWidth: Int,
    targetHeight: Int,
    targetFps: Int,
    bitrateBps: Int,
    maxDurationMs: Int
  ) throws -> (URL, Int) {
    let asset = AVURLAsset(url: inputURL)
    guard let videoTrack = asset.tracks(withMediaType: .video).first else {
      throw NSError(domain: "RastroCompressor", code: 1, userInfo: [
        NSLocalizedDescriptionKey: "No video track found in recording."
      ])
    }

    let outDir = FileManager.default.temporaryDirectory
      .appendingPathComponent("rastro_compressed", isDirectory: true)
    try FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)
    let outputURL = outDir.appendingPathComponent("rastro_\(UUID().uuidString).mp4")
    if FileManager.default.fileExists(atPath: outputURL.path) {
      try? FileManager.default.removeItem(at: outputURL)
    }

    let reader = try AVAssetReader(asset: asset)
    let maxTime = CMTime(value: Int64(maxDurationMs), timescale: 1000)
    let clipDuration = CMTimeMinimum(asset.duration, maxTime)
    reader.timeRange = CMTimeRange(start: .zero, duration: clipDuration)

    // Render upright 720x1280 9:16 portrait frames via AVVideoComposition so
    // sensor rotation metadata is baked in cleanly without distortion.
    let composition = AVMutableVideoComposition()
    composition.frameDuration = CMTime(value: 1, timescale: CMTimeScale(targetFps))
    composition.renderSize = CGSize(width: targetWidth, height: targetHeight)

    let instruction = AVMutableVideoCompositionInstruction()
    instruction.timeRange = CMTimeRange(start: .zero, duration: clipDuration)

    let layerInstruction = AVMutableVideoCompositionLayerInstruction(assetTrack: videoTrack)
    let transform = aspectFillTransform(
      trackSize: videoTrack.naturalSize,
      preferredTransform: videoTrack.preferredTransform,
      targetSize: CGSize(width: targetWidth, height: targetHeight)
    )
    layerInstruction.setTransform(transform, at: .zero)
    instruction.layerInstructions = [layerInstruction]
    composition.instructions = [instruction]

    let readerOutput = AVAssetReaderVideoCompositionOutput(
      videoTracks: [videoTrack],
      videoSettings: [
        kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange
      ]
    )
    readerOutput.videoComposition = composition
    readerOutput.alwaysCopiesSampleData = false
    guard reader.canAdd(readerOutput) else {
      throw NSError(domain: "RastroCompressor", code: 2, userInfo: [
        NSLocalizedDescriptionKey: "Could not attach video reader output."
      ])
    }
    reader.add(readerOutput)

    // Video-only AVAssetWriter (no audio input = zero audio track).
    let writer = try AVAssetWriter(outputURL: outputURL, fileType: .mp4)
    writer.shouldOptimizeForNetworkUse = true

    let videoSettings: [String: Any] = [
      AVVideoCodecKey: AVVideoCodecType.h264,
      AVVideoWidthKey: targetWidth,
      AVVideoHeightKey: targetHeight,
      AVVideoScalingModeKey: AVVideoScalingModeResizeAspectFill,
      AVVideoCompressionPropertiesKey: [
        AVVideoAverageBitRateKey: bitrateBps,
        AVVideoExpectedSourceFrameRateKey: targetFps,
        AVVideoMaxKeyFrameIntervalKey: targetFps,
        AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
        AVVideoAllowFrameReorderingKey: false,
      ],
    ]

    let writerInput = AVAssetWriterInput(mediaType: .video, outputSettings: videoSettings)
    writerInput.expectsMediaDataInRealTime = false
    guard writer.canAdd(writerInput) else {
      throw NSError(domain: "RastroCompressor", code: 3, userInfo: [
        NSLocalizedDescriptionKey: "Could not attach video writer input."
      ])
    }
    writer.add(writerInput)

    guard reader.startReading() else {
      throw reader.error ?? NSError(domain: "RastroCompressor", code: 4, userInfo: [
        NSLocalizedDescriptionKey: "Failed to start AVAssetReader."
      ])
    }
    guard writer.startWriting() else {
      throw writer.error ?? NSError(domain: "RastroCompressor", code: 5, userInfo: [
        NSLocalizedDescriptionKey: "Failed to start AVAssetWriter."
      ])
    }
    writer.startSession(atSourceTime: .zero)

    let minFrameStep = CMTime(value: 1, timescale: CMTimeScale(targetFps))
    var lastWrittenPts = CMTime.invalid

    let semaphore = DispatchSemaphore(value: 0)
    let feedQueue = DispatchQueue(label: "com.alienssyndicate.bruci.rastro.writer")
    writerInput.requestMediaDataWhenReady(on: feedQueue) {
      while writerInput.isReadyForMoreMediaData {
        if let sampleBuffer = readerOutput.copyNextSampleBuffer() {
          let pts = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
          if lastWrittenPts.isValid {
            let delta = CMTimeSubtract(pts, lastWrittenPts)
            if CMTimeCompare(delta, minFrameStep) < 0 {
              continue
            }
          }
          if writerInput.append(sampleBuffer) {
            lastWrittenPts = pts
          }
        } else {
          writerInput.markAsFinished()
          semaphore.signal()
          break
        }
      }
    }
    semaphore.wait()

    let finishSemaphore = DispatchSemaphore(value: 0)
    writer.finishWriting {
      finishSemaphore.signal()
    }
    finishSemaphore.wait()

    if writer.status != .completed {
      try? FileManager.default.removeItem(at: outputURL)
      throw writer.error ?? NSError(domain: "RastroCompressor", code: 6, userInfo: [
        NSLocalizedDescriptionKey: "AVAssetWriter failed with status \(writer.status.rawValue)."
      ])
    }

    let durationMs = max(1, Int((CMTimeGetSeconds(clipDuration) * 1000.0).rounded()))
    return (outputURL, durationMs)
  }

  /// First frame of the compressed video as a small JPEG (360x640), taken from
  /// the final file so it is exactly the frame the video starts on. Returns nil
  /// when it can not be produced; the video is still valid without it.
  private static func createThumbnail(for videoURL: URL) -> String? {
    let asset = AVURLAsset(url: videoURL)
    let generator = AVAssetImageGenerator(asset: asset)
    generator.appliesPreferredTrackTransform = true
    generator.maximumSize = CGSize(width: 360, height: 640)
    generator.requestedTimeToleranceBefore = .zero
    generator.requestedTimeToleranceAfter = .zero
    guard let cgImage = try? generator.copyCGImage(at: .zero, actualTime: nil),
          let data = UIImage(cgImage: cgImage).jpegData(compressionQuality: 0.8) else {
      return nil
    }
    let outputURL = videoURL.deletingLastPathComponent()
      .appendingPathComponent("rastro_thumb_\(UUID().uuidString).jpg")
    do {
      try data.write(to: outputURL, options: .atomic)
      return outputURL.path
    } catch {
      return nil
    }
  }

  private static func aspectFillTransform(
    trackSize: CGSize,
    preferredTransform: CGAffineTransform,
    targetSize: CGSize
  ) -> CGAffineTransform {
    let transformedRect = CGRect(origin: .zero, size: trackSize).applying(preferredTransform)
    let displaySize = CGSize(width: abs(transformedRect.width), height: abs(transformedRect.height))
    guard displaySize.width > 0, displaySize.height > 0 else {
      return preferredTransform
    }

    // Normalize origin to (0, 0) after applying sensor orientation transform.
    var t = preferredTransform.concatenating(
      CGAffineTransform(translationX: -transformedRect.origin.x, y: -transformedRect.origin.y)
    )
    let scale = max(targetSize.width / displaySize.width, targetSize.height / displaySize.height)
    let scaledWidth = displaySize.width * scale
    let scaledHeight = displaySize.height * scale
    let tx = (targetSize.width - scaledWidth) / 2.0
    let ty = (targetSize.height - scaledHeight) / 2.0
    t = t.concatenating(CGAffineTransform(scaleX: scale, y: scale))
    t = t.concatenating(CGAffineTransform(translationX: tx, y: ty))
    return t
  }

  private static func fileSize(of url: URL) -> Int {
    (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
  }
}
