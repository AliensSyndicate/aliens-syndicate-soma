import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/l10n.dart';
import '../../domain/rastro/rastro_rules.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/feedback_views.dart';
import '../../shared/widgets/system_bars.dart';

/// Full-screen silent video recorder for Rastro.
///
/// Enforces the strict 3–5 s duration window, records without an audio track
/// at 720p / 30 fps / ~2 Mbps, previews in a continuous muted loop, and
/// deletes the temporary local file immediately after upload or discard so
/// nothing is saved on the device.
class RastroRecordScreen extends StatefulWidget {
  const RastroRecordScreen({super.key, this.placeName});

  final String? placeName;

  @override
  State<RastroRecordScreen> createState() => _RastroRecordScreenState();
}

class _RastroRecordScreenState extends State<RastroRecordScreen> {
  List<CameraDescription> _cameras = const <CameraDescription>[];
  int _cameraIndex = 0;
  CameraController? _camera;
  bool _cameraFailed = false;

  bool _recording = false;
  Duration _elapsed = Duration.zero;
  Timer? _ticker;
  DateTime? _recordStartedAt;

  XFile? _recordedFile;
  Duration _recordedDuration = Duration.zero;
  VideoPlayerController? _previewController;
  bool _publishing = false;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        if (mounted) setState(() => _cameraFailed = true);
        return;
      }
      await _startCameraAt(_cameraIndex);
    } on Object {
      if (mounted) setState(() => _cameraFailed = true);
    }
  }

  Future<void> _startCameraAt(int index) async {
    final CameraController? previous = _camera;
    _camera = null;
    await previous?.dispose();

    final CameraController next = CameraController(
      _cameras[index],
      ResolutionPreset.high,
      enableAudio: false,
      fps: RastroRules.targetFps,
      videoBitrate: RastroRules.targetVideoBitrate,
    );
    _camera = next;
    try {
      await next.initialize();
      await next.prepareForVideoRecording();
      if (mounted) setState(() => _cameraFailed = false);
    } on Object {
      if (mounted) setState(() => _cameraFailed = true);
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2 || _recording || _recordedFile != null) return;
    _cameraIndex = (_cameraIndex + 1) % _cameras.length;
    await _startCameraAt(_cameraIndex);
  }

  Future<void> _startRecording() async {
    final CameraController? c = _camera;
    if (c == null || !c.value.isInitialized || _recording) return;
    try {
      await c.startVideoRecording();
      _recordStartedAt = DateTime.now();
      setState(() {
        _recording = true;
        _elapsed = Duration.zero;
      });
      _ticker?.cancel();
      _ticker = Timer.periodic(const Duration(milliseconds: 50), (_) {
        if (!mounted || !_recording || _recordStartedAt == null) return;
        final Duration elapsed = DateTime.now().difference(_recordStartedAt!);
        if (elapsed >= RastroRules.maxDuration) {
          setState(() => _elapsed = RastroRules.maxDuration);
          _stopRecording(reachedMax: true);
        } else {
          setState(() => _elapsed = elapsed);
        }
      });
    } on Object {
      if (mounted) {
        showCenterToast(context, context.l10n.errorUnknown, positive: false);
      }
    }
  }

  Future<void> _stopRecording({bool reachedMax = false}) async {
    final CameraController? c = _camera;
    if (c == null || !_recording) return;
    _ticker?.cancel();
    _ticker = null;

    final Duration measured = reachedMax
        ? RastroRules.maxDuration
        : (_recordStartedAt == null
              ? _elapsed
              : DateTime.now().difference(_recordStartedAt!));
    _recordStartedAt = null;
    setState(() => _recording = false);

    XFile? file;
    try {
      file = await c.stopVideoRecording();
    } on Object {
      return;
    }

    final Duration clamped = measured > RastroRules.maxDuration
        ? RastroRules.maxDuration
        : measured;
    final RastroDurationStatus status = RastroRules.validateDuration(clamped);
    if (status != RastroDurationStatus.valid) {
      await _deleteLocalFile(file.path);
      if (!mounted) return;
      showCenterToast(
        context,
        status == RastroDurationStatus.tooShort
            ? context.l10n.rastroDurationTooShort
            : context.l10n.rastroDurationTooLong,
        positive: false,
      );
      setState(() => _elapsed = Duration.zero);
      return;
    }

    await _openPreview(file, clamped);
  }

  Future<void> _openPreview(XFile file, Duration duration) async {
    await _disposePreview();
    final VideoPlayerController preview = VideoPlayerController.file(
      File(file.path),
    );
    _previewController = preview;
    try {
      await preview.initialize();
      await preview.setVolume(0);
      await preview.setLooping(true);
      await preview.play();
      if (!mounted) {
        await preview.dispose();
        await _deleteLocalFile(file.path);
        return;
      }
      setState(() {
        _recordedFile = file;
        _recordedDuration = duration;
      });
    } on Object {
      await preview.dispose();
      await _deleteLocalFile(file.path);
      if (mounted) {
        showCenterToast(context, context.l10n.errorUnknown, positive: false);
      }
    }
  }

  Future<void> _retake() async {
    final String? path = _recordedFile?.path;
    await _disposePreview();
    if (path != null) {
      await _deleteLocalFile(path);
    }
    if (mounted) {
      setState(() {
        _recordedFile = null;
        _recordedDuration = Duration.zero;
        _elapsed = Duration.zero;
      });
    }
  }

  Future<void> _publish() async {
    final XFile? file = _recordedFile;
    if (file == null || _publishing) return;
    final AppLocalizations l10n = context.l10n;
    setState(() => _publishing = true);
    try {
      final Uint8List bytes = await file.readAsBytes();
      await _disposePreview();
      if (!mounted) return;
      await context.services.rastros.publishVideo(
        bytes: bytes,
        duration: _recordedDuration,
        placeName: widget.placeName,
      );
      await _deleteLocalFile(file.path);
      _recordedFile = null;
      if (!mounted) return;
      showCenterToast(context, l10n.rastroPublished, positive: true);
      Navigator.of(context).pop(true);
    } on Object {
      if (mounted) {
        showCenterToast(context, l10n.errorUnknown, positive: false);
      }
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  Future<void> _disposePreview() async {
    final VideoPlayerController? p = _previewController;
    _previewController = null;
    if (p != null) {
      await p.dispose();
    }
  }

  Future<void> _deleteLocalFile(String path) async {
    try {
      final File f = File(path);
      if (await f.exists()) {
        await f.delete();
      }
    } on Object {
      // Best-effort cleanup of temp capture file.
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    final String? leftoverPath = _recordedFile?.path;
    _previewController?.dispose();
    _camera?.dispose();
    if (leftoverPath != null) {
      // Guarantee no captured video remains on the device.
      _deleteLocalFile(leftoverPath);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final bool inPreview = _recordedFile != null;
    final double progress =
        (_elapsed.inMilliseconds / RastroRules.maxDuration.inMilliseconds)
            .clamp(0.0, 1.0);
    final double minMarkerFraction =
        RastroRules.minDuration.inMilliseconds /
        RastroRules.maxDuration.inMilliseconds;
    final bool reachedMinimum = _elapsed >= RastroRules.minDuration;

    return SystemBars.transparent(
      child: Scaffold(
        key: const ValueKey<String>('rastro-record-screen'),
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            // Full-screen camera or looping muted preview.
            if (inPreview &&
                _previewController != null &&
                _previewController!.value.isInitialized)
              FittedBox(
                fit: BoxFit.cover,
                clipBehavior: Clip.hardEdge,
                child: SizedBox(
                  width: _previewController!.value.size.width,
                  height: _previewController!.value.size.height,
                  child: VideoPlayer(_previewController!),
                ),
              )
            else if (_cameraFailed)
              Center(
                child: Padding(
                  padding: Paddings.screen,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const AppIcon(
                        AppIcons.camera,
                        size: IconSizes.lg,
                        color: TextColors.secondary,
                      ),
                      const SizedBox(height: Spacings.md),
                      Text(
                        l10n.rastroCameraUnavailable,
                        style: TextStyles.body.copyWith(
                          color: TextColors.secondary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              )
            else if (_camera != null && _camera!.value.isInitialized)
              FittedBox(
                fit: BoxFit.cover,
                clipBehavior: Clip.hardEdge,
                child: SizedBox(
                  width: _camera!.value.previewSize?.height ?? 720,
                  height: _camera!.value.previewSize?.width ?? 1280,
                  child: CameraPreview(_camera!),
                ),
              )
            else
              const Center(
                child: CircularProgressIndicator(
                  color: BackgroundColors.brand,
                  strokeWidth: Sizes.loaderStroke,
                ),
              ),

            // Top bar: close, 3–5s progress bar, camera switch.
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  Spacings.lg,
                  Spacings.md,
                  Spacings.lg,
                  Spacings.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    // 3–5 s recording progress bar with 3 s minimum notch.
                    if (!inPreview) ...<Widget>[
                      SizedBox(
                        height: 6,
                        child: LayoutBuilder(
                          builder: (BuildContext context, BoxConstraints c) =>
                              Stack(
                                children: <Widget>[
                                  Container(
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: 0.25,
                                      ),
                                      borderRadius: Radii.chip,
                                    ),
                                  ),
                                  FractionallySizedBox(
                                    widthFactor: progress,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: reachedMinimum
                                            ? BackgroundColors.brand
                                            : Colors.white,
                                        borderRadius: Radii.chip,
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    left: c.maxWidth * minMarkerFraction - 1,
                                    top: 0,
                                    bottom: 0,
                                    child: Container(
                                      width: 2,
                                      color: Colors.black,
                                    ),
                                  ),
                                ],
                              ),
                        ),
                      ),
                      const SizedBox(height: Spacings.md),
                    ],
                    Row(
                      children: <Widget>[
                        IconButton(
                          tooltip: l10n.actionCancel,
                          onPressed: _publishing
                              ? null
                              : () => Navigator.of(context).pop(),
                          icon: const AppIcon(
                            AppIcons.close,
                            size: IconSizes.md,
                            color: TextColors.primary,
                          ),
                        ),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                l10n.rastroRecordTitle,
                                style: TextStyles.bodyStrong.copyWith(
                                  color: TextColors.primary,
                                ),
                              ),
                              Text(
                                l10n.rastroRecordHint,
                                style: TextStyles.caption.copyWith(
                                  color: TextColors.secondary,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                        if (!inPreview && _cameras.length > 1)
                          IconButton(
                            tooltip: l10n.actionRetry,
                            onPressed: _recording ? null : _switchCamera,
                            icon: const AppIcon(
                              AppIcons.refresh,
                              size: IconSizes.md,
                              color: TextColors.primary,
                            ),
                          )
                        else
                          const SizedBox(width: 48),
                      ],
                    ),
                    const Spacer(),
                    // Bottom controls: record button or retake/publish bar.
                    if (inPreview)
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: AppButton(
                              label: l10n.rastroRetake,
                              variant: AppButtonVariant.secondary,
                              onPressed: _publishing ? null : _retake,
                            ),
                          ),
                          const SizedBox(width: Spacings.md),
                          Expanded(
                            child: AppButton(
                              label: _publishing
                                  ? l10n.rastroUploading
                                  : l10n.rastroPublish,
                              loading: _publishing,
                              onPressed: _publishing ? null : _publish,
                            ),
                          ),
                        ],
                      )
                    else
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          if (_recording)
                            Padding(
                              padding: const EdgeInsets.only(
                                bottom: Spacings.sm,
                              ),
                              child: Text(
                                '${(_elapsed.inMilliseconds / 1000).toStringAsFixed(1)}s / 5.0s',
                                style: TextStyles.bodyStrong.copyWith(
                                  color: reachedMinimum
                                      ? BackgroundColors.brand
                                      : TextColors.primary,
                                ),
                              ),
                            )
                          else
                            Padding(
                              padding: const EdgeInsets.only(
                                bottom: Spacings.sm,
                              ),
                              child: Text(
                                l10n.rastroHoldToRecord,
                                style: TextStyles.caption.copyWith(
                                  color: TextColors.secondary,
                                ),
                              ),
                            ),
                          GestureDetector(
                            key: const ValueKey<String>('rastro-record-button'),
                            onTap: _cameraFailed
                                ? null
                                : (_recording
                                      ? () => _stopRecording()
                                      : _startRecording),
                            child: Container(
                              width: 76,
                              height: 76,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: _recording
                                      ? BackgroundColors.brand
                                      : Colors.white,
                                  width: 4,
                                ),
                              ),
                              padding: const EdgeInsets.all(6),
                              child: AnimatedContainer(
                                duration: MotionDurations.fast,
                                decoration: BoxDecoration(
                                  color: _recording
                                      ? BackgroundColors.brand
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(
                                    _recording ? 12 : 999,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
