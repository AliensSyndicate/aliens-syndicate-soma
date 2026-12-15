import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../../app/app_scope.dart';
import '../../app/app_services.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/l10n.dart';
import '../../core/utils/geo.dart';
import '../../data/models/circle.dart';
import '../../data/models/circle_member.dart';
import '../../data/models/member_location.dart';
import '../../domain/rastro/rastro_rules.dart';
import '../../services/notifications/publish_notification_runner.dart';
import '../../services/rastro/rastro_performance_monitor.dart';
import '../../services/rastro/rastro_video_compressor.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/app_list_tile.dart';
import '../../shared/widgets/feedback_views.dart';
import '../../shared/widgets/floating_map_button.dart';
import '../../shared/widgets/glass_surface.dart';
import '../../shared/widgets/system_bars.dart';

class RastroRecordScreen extends StatefulWidget {
  const RastroRecordScreen({
    super.key,
    this.placeName,
    this.pickForCheckIn = false,
    this.initialPreviewForTest,
  });

  final String? placeName;

  /// Quando verdadeiro, devolve o vídeo comprimido para anexar a um Check-in sem publicar diretamente.
  final bool pickForCheckIn;

  /// Usado apenas em testes de widget para abrir diretamente a etapa de pré-visualização.
  final CompressedRastroVideo? initialPreviewForTest;

  @override
  State<RastroRecordScreen> createState() => _RastroRecordScreenState();
}

class _RastroRecordScreenState extends State<RastroRecordScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  List<CameraDescription> _cameras = const <CameraDescription>[];
  int _cameraIndex = 0;
  CameraController? _camera;
  bool _cameraFailed = false;

  bool _recording = false;
  bool _startingRecording = false;
  bool _stopPending = false;
  bool _compressing = false;
  DateTime? _recordStartedAt;
  late final AnimationController _recordProgress = AnimationController(
    vsync: this,
    duration: RastroRules.maxDuration,
  );

  CompressedRastroVideo? _compressedVideo;
  VideoPlayerController? _previewController;
  final TextEditingController _commentController = TextEditingController();
  String? _selectedCircleId;
  bool _publishing = false;
  double _horizontalDragDx = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _recordProgress.addStatusListener(_onProgressStatusChanged);
    if (widget.initialPreviewForTest != null) {
      _compressedVideo = widget.initialPreviewForTest;
    } else {
      _initCamera();
    }
  }

  void _onProgressStatusChanged(AnimationStatus status) {
    if (status == AnimationStatus.completed && _recording && mounted) {
      _stopRecording(reachedMax: true);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final VideoPlayerController? preview = _previewController;
    if (preview != null && preview.value.isInitialized) {
      if (state == AppLifecycleState.paused ||
          state == AppLifecycleState.inactive) {
        preview.pause();
      } else if (state == AppLifecycleState.resumed && !_publishing) {
        preview.play();
      }
    }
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
      ResolutionPreset.veryHigh,
      enableAudio: false,
      fps: RastroRules.captureFps,
    );
    _camera = next;
    try {
      await next.initialize();
      try {
        await next.lockCaptureOrientation(DeviceOrientation.portraitUp);
      } on Object {
        // Alguns emuladores não suportam travar a orientação de captura.
      }
      await next.prepareForVideoRecording();
      if (mounted) setState(() => _cameraFailed = false);
    } on Object {
      if (mounted) setState(() => _cameraFailed = true);
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2 ||
        _recording ||
        _compressing ||
        _compressedVideo != null) {
      return;
    }
    _cameraIndex = (_cameraIndex + 1) % _cameras.length;
    await _startCameraAt(_cameraIndex);
  }

  Future<void> _onHoldStart() async {
    final CameraController? c = _camera;
    if (c == null ||
        !c.value.isInitialized ||
        _recording ||
        _startingRecording ||
        _compressing ||
        _compressedVideo != null) {
      return;
    }
    _startingRecording = true;
    _stopPending = false;
    try {
      await c.startVideoRecording();
      if (!mounted) return;
      _recordStartedAt = DateTime.now();
      setState(() => _recording = true);
      _recordProgress.forward(from: 0);
      _startingRecording = false;
      if (_stopPending) {
        _stopPending = false;
        await _stopRecording();
        return;
      }
    } on Object {
      _startingRecording = false;
      _stopPending = false;
      _recordProgress.reset();
      if (mounted) {
        showCenterToast(context, context.l10n.errorUnknown, positive: false);
      }
    }
  }

  void _onHoldEnd() {
    if (_startingRecording) {
      _stopPending = true;
      return;
    }
    if (_recording) {
      _stopRecording();
    }
  }

  Future<void> _stopRecording({bool reachedMax = false}) async {
    final CameraController? c = _camera;
    if (c == null || !_recording) return;
    _recordProgress.stop();

    final Duration measured = reachedMax
        ? RastroRules.maxDuration
        : (_recordStartedAt == null
              ? Duration(
                  milliseconds:
                      (_recordProgress.value *
                              RastroRules.maxDuration.inMilliseconds)
                          .round(),
                )
              : DateTime.now().difference(_recordStartedAt!));
    _recordStartedAt = null;
    if (mounted) setState(() => _recording = false);

    XFile? rawFile;
    try {
      rawFile = await c.stopVideoRecording();
    } on Object {
      _recordProgress.reset();
      return;
    }

    final Duration clamped = measured > RastroRules.maxDuration
        ? RastroRules.maxDuration
        : measured;
    final RastroDurationStatus status = RastroRules.validateDuration(clamped);
    if (status != RastroDurationStatus.valid || !mounted) {
      await _deleteLocalFile(rawFile.path);
      _recordProgress.reset();
      return;
    }

    await _compressAndOpenPreview(rawFile, clamped);
  }

  Future<void> _compressAndOpenPreview(XFile rawFile, Duration duration) async {
    setState(() => _compressing = true);
    CompressedRastroVideo? compressed;
    final RastroPerformanceMonitor monitor =
        context.services.rastroMediaCache.monitor;
    try {
      compressed = await context.services.backends.rastroCompressor.compress(
        inputPath: rawFile.path,
        duration: duration,
      );
      monitor.recordCompressedSize(compressed.sizeBytes);
      if (!mounted) {
        await _deleteLocalFile(compressed.outputPath);
        final String? thumb = compressed.thumbnailPath;
        if (thumb != null) await _deleteLocalFile(thumb);
        return;
      }
      await _openPreview(compressed);
    } on Object catch (error, stackTrace) {
      debugPrint('Rastro compression failed: $error\n$stackTrace');
      await _deleteLocalFile(rawFile.path);
      if (compressed != null) {
        await _deleteLocalFile(compressed.outputPath);
      }
      if (mounted) {
        _recordProgress.reset();
        showCenterToast(
          context,
          context.l10n.rastroCompressionFailed,
          positive: false,
        );
      }
    } finally {
      if (mounted) setState(() => _compressing = false);
    }
  }

  Future<void> _openPreview(CompressedRastroVideo compressed) async {
    await _disposePreview();
    final VideoPlayerController preview = VideoPlayerController.file(
      File(compressed.outputPath),
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    _previewController = preview;
    try {
      await preview.initialize();
      await preview.setVolume(0);
      await preview.setPlaybackSpeed(1.0);
      await preview.setLooping(true);
      await preview.play();
      if (!mounted) {
        await preview.dispose();
        await _deleteLocalFile(compressed.outputPath);
        return;
      }
      setState(() {
        _compressedVideo = compressed;
      });
    } on Object {
      await preview.dispose();
      await _deleteLocalFile(compressed.outputPath);
      if (mounted) {
        _recordProgress.reset();
        showCenterToast(context, context.l10n.errorUnknown, positive: false);
      }
    }
  }

  Future<void> _retake() async {
    final String? path = _compressedVideo?.outputPath;
    final String? thumb = _compressedVideo?.thumbnailPath;
    await _disposePreview();
    if (path != null) {
      await _deleteLocalFile(path);
    }
    if (thumb != null) await _deleteLocalFile(thumb);
    if (mounted) {
      _recordProgress.reset();
      _commentController.clear();
      setState(() {
        _compressedVideo = null;
      });
    }
  }

  Future<void> _handleClose() async {
    if (_publishing || _compressing) return;
    if (_compressedVideo != null) {
      await _retake();
      return;
    }
    Navigator.of(context).pop();
  }

  ({
    String? placeLabel,
    String? address,
    String? geoLabel,
    GeoCoordinate? coordinate,
  })
  _currentLocationInfo(BuildContext context) {
    final circles = context.services.circles;
    final String? uid = circles.uid;
    MemberLocation? loc;
    if (uid != null) {
      final CircleMember? me = circles.members
          .where((CircleMember m) => m.uid == uid)
          .firstOrNull;
      loc = me?.location;
      final String? circleId = circles.activeCircle?.id;
      if (loc == null && circleId != null) {
        loc = circles.lastOwnLocationIn(circleId);
      }
    }
    final String? address =
        loc?.address != null && loc!.address!.trim().isNotEmpty
        ? loc.address!.trim()
        : null;
    final String? place =
        (widget.placeName != null && widget.placeName!.trim().isNotEmpty)
        ? widget.placeName!.trim()
        : address;
    final GeoCoordinate? coord = loc?.coordinate;
    final String? geo = coord == null
        ? null
        : '${coord.latitude.toStringAsFixed(4)}, ${coord.longitude.toStringAsFixed(4)}';
    return (
      placeLabel: place,
      address: address,
      geoLabel: geo,
      coordinate: coord,
    );
  }

  Circle? _resolvedTargetCircle(BuildContext context) {
    final circles = context.services.circles;
    if (_selectedCircleId != null) {
      final Circle? match = circles.circles
          .where((Circle c) => c.id == _selectedCircleId)
          .firstOrNull;
      if (match != null) return match;
    }
    return circles.activeCircle ?? circles.circles.firstOrNull;
  }

  void _pickTargetGroup() {
    final circles = context.services.circles;
    final List<Circle> allGroups = circles.circles;
    if (allGroups.isEmpty) return;
    final String? currentId = _resolvedTargetCircle(context)?.id;
    final AppLocalizations l10n = context.l10n;
    showAppBottomSheet<void>(
      context,
      title: l10n.rastroSelectGroupTitle,
      builder: (BuildContext sheetContext) => Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (final Circle group in allGroups)
            AppListTile(
              leading: const AppIcon(
                AppIcons.tabGroups,
                size: IconSizes.md,
                color: BackgroundColors.brand,
              ),
              title: group.name,
              trailing: group.id == currentId
                  ? const AppIcon(
                      AppIcons.check,
                      size: IconSizes.md,
                      color: BackgroundColors.brand,
                    )
                  : null,
              onTap: () {
                setState(() => _selectedCircleId = group.id);
                Navigator.of(sheetContext).pop();
              },
            ),
          const SizedBox(height: Spacings.md),
        ],
      ),
    );
  }

  Future<void> _publish() async {
    final CompressedRastroVideo? compressed = _compressedVideo;
    if (compressed == null || _publishing || _compressing) return;
    if (widget.pickForCheckIn) {
      await _disposePreview();
      _compressedVideo = null;
      if (mounted) Navigator.of(context).pop(compressed);
      return;
    }
    final AppServices services = context.services;
    final AppLocalizations l10n = context.l10n;
    final locInfo = _currentLocationInfo(context);
    final Circle? targetCircle = _resolvedTargetCircle(context);
    final String? caption = _commentController.text.trim().isEmpty
        ? null
        : _commentController.text.trim();
    final String? placeName = locInfo.placeLabel ?? locInfo.geoLabel;

    // Transfere posse dos arquivos temporários para a tarefa em segundo plano antes de fechar a tela.
    _publishing = true;
    _compressedVideo = null;
    _commentController.clear();
    await _disposePreview();

    unawaited(
      PublishNotificationRunner.run<void>(
        notifications: services.backends.notifications,
        inProgressTitle: l10n.notifPublishingRastroTitle,
        inProgressBody: l10n.notifPublishingBody,
        doneTitle: l10n.notifRastroPublishedTitle,
        doneBody: placeName != null && placeName.isNotEmpty
            ? placeName
            : l10n.notifRastroPublishedBody,
        failedTitle: l10n.notifPublishFailedTitle,
        failedBody: l10n.errorUnknown,
        task: () async {
          try {
            final Uint8List bytes = await File(
              compressed.outputPath,
            ).readAsBytes();
            final String? thumbPath = compressed.thumbnailPath;
            final Uint8List? thumbBytes = thumbPath == null
                ? null
                : await File(thumbPath).readAsBytes();
            await services.rastros.publishVideo(
              bytes: bytes,
              thumbnailBytes: thumbBytes,
              duration: compressed.duration,
              circleId: targetCircle?.id,
              caption: caption,
              placeName: placeName,
              address: locInfo.address,
              coordinate: locInfo.coordinate,
              width: compressed.width,
              height: compressed.height,
              fps: compressed.fps,
              bitrateBps: compressed.bitrateBps,
            );
          } finally {
            await _deleteLocalFile(compressed.outputPath);
            if (compressed.thumbnailPath != null) {
              await _deleteLocalFile(compressed.thumbnailPath!);
            }
          }
        },
      ),
    );

    if (mounted) {
      Navigator.of(context).pop(true);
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
      // Limpeza melhor-esforço de arquivo temporário.
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _commentController.dispose();
    _recordProgress.removeStatusListener(_onProgressStatusChanged);
    _recordProgress.dispose();
    final String? leftoverPath = _compressedVideo?.outputPath;
    final String? leftoverThumb = _compressedVideo?.thumbnailPath;
    if (leftoverThumb != null) _deleteLocalFile(leftoverThumb);
    _previewController?.dispose();
    _camera?.dispose();
    if (leftoverPath != null) {
      _deleteLocalFile(leftoverPath);
    }
    super.dispose();
  }

  static ({double segment1, double segment2}) _splitProgress(double t) {
    final double minFraction =
        RastroRules.minDuration.inMilliseconds /
        RastroRules.maxDuration.inMilliseconds;
    final double seg1 = (t / minFraction).clamp(0.0, 1.0);
    final double seg2 = ((t - minFraction) / (1.0 - minFraction)).clamp(
      0.0,
      1.0,
    );
    return (segment1: seg1, segment2: seg2);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final bool inPreview = _compressedVideo != null;
    final locInfo = _currentLocationInfo(context);

    return SystemBars(
      color: BackgroundColors.screen,
      child: Scaffold(
        key: const ValueKey<String>('rastro-record-screen'),
        backgroundColor: BackgroundColors.screen,
        // Preserva o tamanho e estado do vídeo enquanto o teclado sobe na etapa de comentário.
        resizeToAvoidBottomInset: false,
        body: SafeArea(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: (_) => _horizontalDragDx = 0,
            onHorizontalDragUpdate: (DragUpdateDetails details) {
              if (_recording || _compressing || _publishing) return;
              _horizontalDragDx += details.delta.dx;
            },
            onHorizontalDragEnd: (DragEndDetails details) {
              if (_recording || _compressing || _publishing) return;
              final double velocity = details.primaryVelocity ?? 0;
              if (velocity > 280 || _horizontalDragDx > 90) {
                if (inPreview) {
                  _retake();
                } else {
                  Navigator.of(context).pop();
                }
              }
              _horizontalDragDx = 0;
            },
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                const double minBottomBarHeight = 40;
                final double maxCameraHeight = math.max(
                  0,
                  constraints.maxHeight - minBottomBarHeight,
                );
                final double idealCameraHeight = constraints.maxWidth * 16 / 9;
                final double cameraHeight = math.min(
                  idealCameraHeight,
                  maxCameraHeight,
                );

                return Column(
                  children: <Widget>[
                    SizedBox(
                      height: cameraHeight,
                      child: Center(
                        child: AspectRatio(
                          key: const ValueKey<String>('rastro-aspect-9-16'),
                          aspectRatio: RastroRules.aspectRatio,
                          child: ClipRRect(
                            borderRadius: Radii.card,
                            child: Stack(
                              fit: StackFit.expand,
                              children: <Widget>[
                                ColoredBox(
                                  color: Colors.black,
                                  child:
                                      inPreview &&
                                          _previewController != null &&
                                          _previewController!
                                              .value
                                              .isInitialized
                                      ? FittedBox(
                                          fit: BoxFit.cover,
                                          clipBehavior: Clip.hardEdge,
                                          child: SizedBox(
                                            width: _previewController!
                                                .value
                                                .size
                                                .width,
                                            height: _previewController!
                                                .value
                                                .size
                                                .height,
                                            child: VideoPlayer(
                                              _previewController!,
                                            ),
                                          ),
                                        )
                                      : _cameraFailed
                                      ? Center(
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
                                                const SizedBox(
                                                  height: Spacings.md,
                                                ),
                                                Text(
                                                  l10n.rastroCameraUnavailable,
                                                  style: TextStyles.body
                                                      .copyWith(
                                                        color: TextColors
                                                            .secondary,
                                                      ),
                                                  textAlign: TextAlign.center,
                                                ),
                                              ],
                                            ),
                                          ),
                                        )
                                      : (_camera != null &&
                                            _camera!.value.isInitialized)
                                      ? FittedBox(
                                          fit: BoxFit.cover,
                                          clipBehavior: Clip.hardEdge,
                                          child: SizedBox(
                                            width:
                                                _camera!
                                                    .value
                                                    .previewSize
                                                    ?.height ??
                                                1080,
                                            height:
                                                _camera!
                                                    .value
                                                    .previewSize
                                                    ?.width ??
                                                1920,
                                            child: CameraPreview(_camera!),
                                          ),
                                        )
                                      : const Center(
                                          child: CircularProgressIndicator(
                                            color: BackgroundColors.brand,
                                            strokeWidth: Sizes.loaderStroke,
                                          ),
                                        ),
                                ),

                                if (_compressing)
                                  ColoredBox(
                                    color: Colors.black.withValues(alpha: 0.45),
                                    child: Center(
                                      child: GlassSurface(
                                        borderRadius: Radii.card,
                                        color: Glass.sheetTint,
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: Spacings.xl,
                                            vertical: Spacings.lg,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: <Widget>[
                                              const SizedBox(
                                                width: Sizes.loaderSmall,
                                                height: Sizes.loaderSmall,
                                                child:
                                                    CircularProgressIndicator(
                                                      color: BackgroundColors
                                                          .brand,
                                                      strokeWidth: 2,
                                                    ),
                                              ),
                                              const SizedBox(
                                                width: Spacings.md,
                                              ),
                                              Text(
                                                l10n.rastroCompressing,
                                                style: TextStyles.bodyStrong,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),

                                Positioned(
                                  top: Spacings.md,
                                  left: Spacings.lg,
                                  right: Spacings.lg,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: <Widget>[
                                      if (!inPreview) ...<Widget>[
                                        RepaintBoundary(
                                          child: AnimatedBuilder(
                                            animation: _recordProgress,
                                            builder: (BuildContext context, _) {
                                              final seg = _splitProgress(
                                                _recordProgress.value,
                                              );
                                              return _SplitRecordProgressBar(
                                                key: const ValueKey<String>(
                                                  'rastro-split-progress',
                                                ),
                                                segment1: seg.segment1,
                                                segment2: seg.segment2,
                                              );
                                            },
                                          ),
                                        ),
                                        const SizedBox(height: Spacings.md),
                                      ],
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: <Widget>[
                                          FloatingMapButton(
                                            key: const ValueKey<String>(
                                              'rastro-record-close',
                                            ),
                                            icon: AppIcons.close,
                                            tooltip: l10n.actionCancel,
                                            onPressed: _handleClose,
                                          ),
                                          const SizedBox(width: Spacings.sm),
                                          Expanded(
                                            child: Center(
                                              child: _LocationGlassPill(
                                                key: const ValueKey<String>(
                                                  'rastro-record-location',
                                                ),
                                                placeLabel: locInfo.placeLabel,
                                                geoLabel: locInfo.geoLabel,
                                                iconColor: inPreview
                                                    ? TextColors.primary
                                                    : BackgroundColors.brand,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: Spacings.sm),
                                          if (!inPreview)
                                            Opacity(
                                              opacity:
                                                  _cameras.length > 1 &&
                                                      !_recording &&
                                                      !_compressing
                                                  ? 1
                                                  : 0.45,
                                              child: FloatingMapButton(
                                                key: const ValueKey<String>(
                                                  'rastro-record-flip-camera',
                                                ),
                                                icon: AppIcons.switchCamera,
                                                tooltip: l10n.actionRetry,
                                                onPressed:
                                                    _cameras.length > 1 &&
                                                        !_recording &&
                                                        !_compressing
                                                    ? _switchCamera
                                                    : () {},
                                              ),
                                            )
                                          else
                                            const SizedBox(
                                              width: Sizes.floatingButton,
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),

                                Positioned(
                                  left: Spacings.lg,
                                  right: Spacings.lg,
                                  bottom:
                                      20 +
                                      (inPreview
                                          ? MediaQuery.viewInsetsOf(
                                              context,
                                            ).bottom
                                          : 0),
                                  child: inPreview
                                      ? Column(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: <Widget>[
                                            if (!widget.pickForCheckIn) ...<Widget>[
                                              TextField(
                                                key: const ValueKey<String>(
                                                  'rastro-comment-field',
                                                ),
                                                controller: _commentController,
                                                enabled: !_publishing,
                                                maxLength: 300,
                                                minLines: 1,
                                                maxLines: 3,
                                                textInputAction:
                                                    TextInputAction.done,
                                                textCapitalization:
                                                    TextCapitalization
                                                        .sentences,
                                                cursorColor: TextColors.primary,
                                                style: TextStyles.body.copyWith(
                                                  color: TextColors.primary,
                                                ),
                                                decoration: InputDecoration(
                                                  hintText:
                                                      l10n.rastroCommentHint,
                                                  hintStyle: TextStyles.body
                                                      .copyWith(
                                                        color: TextColors
                                                            .primary
                                                            .withValues(
                                                              alpha: 0.72,
                                                            ),
                                                      ),
                                                  counterText: '',
                                                  filled: false,
                                                  fillColor: Colors.transparent,
                                                  isCollapsed: true,
                                                  contentPadding:
                                                      const EdgeInsets.symmetric(
                                                        vertical: Spacings.xs,
                                                      ),
                                                  border: InputBorder.none,
                                                  enabledBorder:
                                                      InputBorder.none,
                                                  focusedBorder:
                                                      InputBorder.none,
                                                  disabledBorder:
                                                      InputBorder.none,
                                                  errorBorder: InputBorder.none,
                                                  focusedErrorBorder:
                                                      InputBorder.none,
                                                ),
                                              ),
                                              const SizedBox(
                                                height: Spacings.md,
                                              ),
                                            ],
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: <Widget>[
                                                if (!widget.pickForCheckIn)
                                                  Flexible(
                                                    child: _GroupPickerButton(
                                                      key:
                                                          const ValueKey<
                                                            String
                                                          >(
                                                            'rastro-group-picker',
                                                          ),
                                                      groupName:
                                                          _resolvedTargetCircle(
                                                            context,
                                                          )?.name ??
                                                          l10n.rastroSelectGroupTitle,
                                                      enabled: !_publishing,
                                                      onPressed:
                                                          _pickTargetGroup,
                                                    ),
                                                  )
                                                else
                                                  const SizedBox.shrink(),
                                                const SizedBox(
                                                  width: Spacings.md,
                                                ),
                                                AppButton(
                                                  key: const ValueKey<String>(
                                                    'rastro-publish-button',
                                                  ),
                                                  label: widget.pickForCheckIn
                                                      ? l10n.actionDone
                                                      : (_publishing
                                                            ? l10n.rastroUploading
                                                            : l10n.rastroPublish),
                                                  variant:
                                                      AppButtonVariant.primary,
                                                  expand: false,
                                                  loading: _publishing,
                                                  onPressed: _publishing
                                                      ? null
                                                      : _publish,
                                                ),
                                              ],
                                            ),
                                          ],
                                        )
                                      : Center(
                                          child: _HoldRecordButton(
                                            key: const ValueKey<String>(
                                              'rastro-record-button',
                                            ),
                                            enabled:
                                                !_cameraFailed && !_compressing,
                                            recording: _recording,
                                            progress: _recordProgress,
                                            onHoldStart: _onHoldStart,
                                            onHoldEnd: _onHoldEnd,
                                          ),
                                        ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                    Expanded(
                      child: Center(
                        child: inPreview
                            ? const SizedBox.shrink()
                            : Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: Spacings.lg,
                                ),
                                child: Text(
                                  l10n.rastroRecordHint,
                                  style: TextStyles.caption.copyWith(
                                    color: TextColors.secondary,
                                  ),
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _SplitRecordProgressBar extends StatelessWidget {
  const _SplitRecordProgressBar({
    super.key,
    required this.segment1,
    required this.segment2,
  });

  final double segment1;
  final double segment2;

  static const Color _limeSpecular = Color(0xFFF4FFDF);
  static const Color _limeOrigin = BackgroundColors.brand;
  static const Color _limeVibrant = Color(0xFFC5FA78);

  @override
  Widget build(BuildContext context) => Row(
    children: <Widget>[
      Expanded(
        flex: 3,
        child: _SegmentTrack(
          key: const ValueKey<String>('rastro-progress-seg1'),
          progress: segment1,
          fillDecoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: Radii.chip,
          ),
        ),
      ),
      const SizedBox(width: 6),
      Expanded(
        flex: 2,
        child: _SegmentTrack(
          key: const ValueKey<String>('rastro-progress-seg2'),
          progress: segment2,
          fillDecoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: <Color>[_limeSpecular, _limeOrigin, _limeVibrant],
            ),
            borderRadius: Radii.chip,
            boxShadow: segment2 > 0
                ? <BoxShadow>[
                    BoxShadow(
                      color: BackgroundColors.brand.withValues(alpha: 0.55),
                      blurRadius: 8,
                    ),
                  ]
                : null,
          ),
        ),
      ),
    ],
  );
}

class _SegmentTrack extends StatelessWidget {
  const _SegmentTrack({
    super.key,
    required this.progress,
    required this.fillDecoration,
  });

  final double progress;
  final BoxDecoration fillDecoration;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 6,
    child: ClipRRect(
      borderRadius: Radii.chip,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  Colors.white.withValues(alpha: 0.42),
                  Colors.white.withValues(alpha: 0.16),
                  Colors.white.withValues(alpha: 0.30),
                ],
              ),
              borderRadius: Radii.chip,
            ),
          ),
          if (progress > 0)
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: progress,
              child: DecoratedBox(decoration: fillDecoration),
            ),
        ],
      ),
    ),
  );
}

class _LocationGlassPill extends StatelessWidget {
  const _LocationGlassPill({
    super.key,
    required this.placeLabel,
    required this.geoLabel,
    this.iconColor = BackgroundColors.brand,
  });

  final String? placeLabel;
  final String? geoLabel;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    if (placeLabel == null && geoLabel == null) {
      return const SizedBox.shrink();
    }
    return GlassSurface(
      borderRadius: Radii.chip,
      color: Glass.tint,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Spacings.md,
          vertical: Spacings.xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            AppIcon(AppIcons.tabFeed, size: IconSizes.sm, color: iconColor),
            const SizedBox(width: Spacings.xs),
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (placeLabel != null)
                    Text(
                      placeLabel!,
                      style: TextStyles.caption.copyWith(
                        color: TextColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  if (geoLabel != null)
                    Text(
                      geoLabel!,
                      style: TextStyles.caption.copyWith(
                        color: TextColors.secondary,
                        fontSize: 10,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupPickerButton extends StatelessWidget {
  const _GroupPickerButton({
    super.key,
    required this.groupName,
    required this.enabled,
    required this.onPressed,
  });

  final String groupName;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: Heights.button,
    child: GlassSurface(
      borderRadius: Radii.button,
      color: Glass.tint,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: enabled ? onPressed : null,
          borderRadius: Radii.button,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Spacings.lg),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const AppIcon(
                  AppIcons.tabGroups,
                  size: IconSizes.sm,
                  color: TextColors.primary,
                ),
                const SizedBox(width: Spacings.xs),
                Flexible(
                  child: Text(
                    groupName,
                    style: TextStyles.bodyStrong,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _HoldRecordButton extends StatelessWidget {
  const _HoldRecordButton({
    super.key,
    required this.enabled,
    required this.recording,
    required this.progress,
    required this.onHoldStart,
    required this.onHoldEnd,
  });

  final bool enabled;
  final bool recording;
  final Animation<double> progress;
  final VoidCallback onHoldStart;
  final VoidCallback onHoldEnd;

  static const double _outerSize = 84;
  static const double _ringStroke = 4.5;
  static const double _ringGap = 5;

  @override
  Widget build(BuildContext context) {
    final double innerSize = _outerSize - (_ringStroke + _ringGap) * 2;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => onHoldStart() : null,
      onTapUp: enabled ? (_) => onHoldEnd() : null,
      onTapCancel: enabled ? onHoldEnd : null,
      child: SizedBox(
        width: _outerSize,
        height: _outerSize,
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _RecordRingPainter(
              strokeWidth: _ringStroke,
              progress: progress,
            ),
            child: Center(
              child: AnimatedScale(
                scale: recording ? 0.88 : 1.0,
                duration: MotionDurations.fast,
                curve: Curves.easeOutCubic,
                child: ClipOval(
                  child: SizedBox(
                    width: innerSize,
                    height: innerSize,
                    child: GlassSurface(
                      borderRadius: BorderRadius.circular(innerSize / 2),
                      color: recording ? Glass.secondary : Glass.tint,
                      child: AnimatedContainer(
                        duration: MotionDurations.fast,
                        curve: Curves.easeOutCubic,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: recording
                              ? Glass.secondary.withValues(alpha: 0.45)
                              : Colors.transparent,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RecordRingPainter extends CustomPainter {
  const _RecordRingPainter({required this.strokeWidth, required this.progress})
    : super(repaint: progress);

  final double strokeWidth;
  final Animation<double> progress;

  static const Color _limeSpecular = Color(0xFFF4FFDF);
  static const Color _limeOrigin = BackgroundColors.brand;
  static const Color _limeVibrant = Color(0xFFC5FA78);

  @override
  void paint(Canvas canvas, Size size) {
    final double t = progress.value;
    final double minFraction =
        RastroRules.minDuration.inMilliseconds /
        RastroRules.maxDuration.inMilliseconds;
    final double segment1 = (t / minFraction).clamp(0.0, 1.0);
    final double segment2 = ((t - minFraction) / (1.0 - minFraction)).clamp(
      0.0,
      1.0,
    );

    final Offset center = size.center(Offset.zero);
    final double radius = size.shortestSide / 2 - strokeWidth / 2;
    final Rect arcRect = Rect.fromCircle(center: center, radius: radius);

    final Paint trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[
          Colors.white.withValues(alpha: 0.42),
          Colors.white.withValues(alpha: 0.16),
          Colors.white.withValues(alpha: 0.30),
        ],
      ).createShader(arcRect);
    canvas.drawCircle(center, radius, trackPaint);

    const double startAngle = -math.pi / 2;
    const double seg1MaxSweep = math.pi * 2 * (3 / 5);
    const double seg2MaxSweep = math.pi * 2 * (2 / 5);

    if (segment1 > 0) {
      final Paint seg1Paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..color = Colors.white;
      canvas.drawArc(
        arcRect,
        startAngle,
        seg1MaxSweep * segment1,
        false,
        seg1Paint,
      );
    }

    if (segment2 > 0) {
      final double seg2Start = startAngle + seg1MaxSweep;
      final double seg2Sweep = seg2MaxSweep * segment2;

      final Paint glowPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth + 3
        ..strokeCap = StrokeCap.round
        ..color = BackgroundColors.brand.withValues(alpha: 0.40)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
      canvas.drawArc(arcRect, seg2Start, seg2Sweep, false, glowPaint);

      final Paint seg2Paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..shader = const SweepGradient(
          transform: GradientRotation(startAngle),
          colors: <Color>[
            _limeSpecular,
            _limeOrigin,
            _limeVibrant,
            _limeOrigin,
          ],
        ).createShader(arcRect);
      canvas.drawArc(arcRect, seg2Start, seg2Sweep, false, seg2Paint);
    }
  }

  @override
  bool shouldRepaint(_RecordRingPainter oldDelegate) =>
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.progress != progress;
}
