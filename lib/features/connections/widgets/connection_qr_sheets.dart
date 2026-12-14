import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../app/app_scope.dart';
import '../../../core/design/tokens.dart';
import '../../../core/l10n/l10n.dart';
import '../../../data/models/connection_user.dart';
import '../../../domain/connections/user_code.dart';
import '../../../shared/widgets/app_bottom_sheet.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_icon.dart';
import '../../../shared/widgets/feedback_views.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../connections_controller.dart';

/// Shows the signed-in person's QR Code and `#ABCD1234` code, with copy and
/// share actions.
Future<void> showConnectionMyQrSheet(
  BuildContext context, {
  required ConnectionsController controller,
  String? initialCode,
}) => showAppBottomSheet<void>(
  context,
  title: context.l10n.connectionsMyQr,
  builder: (_) => _ConnectionMyQrSheet(
    controller: controller,
    initialCode: initialCode,
  ),
);

/// Opens the camera QR scanner and returns the matched [ConnectionUser] when a
/// valid Bruci code is scanned.
Future<ConnectionUser?> showConnectionScanSheet(
  BuildContext context, {
  required ConnectionsController controller,
}) => showAppBottomSheet<ConnectionUser>(
  context,
  title: context.l10n.connectionsScan,
  builder: (_) => _ConnectionScanSheet(controller: controller),
);

class _ConnectionMyQrSheet extends StatefulWidget {
  const _ConnectionMyQrSheet({
    required this.controller,
    this.initialCode,
  });

  final ConnectionsController controller;
  final String? initialCode;

  @override
  State<_ConnectionMyQrSheet> createState() => _ConnectionMyQrSheetState();
}

class _ConnectionMyQrSheetState extends State<_ConnectionMyQrSheet> {
  String? _code;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _code = UserCode.normalize(widget.initialCode);
    if (_code == null) {
      unawaited(_ensureCode());
    }
  }

  Future<void> _ensureCode() async {
    setState(() => _loading = true);
    try {
      final String? ensured = await widget.controller.ensureCode();
      if (!mounted) return;
      setState(() {
        _code = UserCode.normalize(ensured);
        _loading = false;
      });
    } on Object catch (error) {
      debugPrint('ensureCode failed: $error');
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _copy(String formatted) async {
    await Clipboard.setData(ClipboardData(text: formatted));
    if (!mounted) return;
    showAppSnack(context, context.l10n.connectionsCodeCopied);
  }

  Future<void> _share(String formatted) async {
    final String text = context.l10n.connectionsShareText(formatted);
    await context.services.backends.actions.shareText(text);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final String? code = _code;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        Spacings.xl,
        Spacings.sm,
        Spacings.xl,
        Spacings.xl,
      ),
      child: _loading
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: Spacings.xxxl),
              child: Center(child: LoadingIndicator()),
            )
          : code == null
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                EmptyState(
                  icon: AppIcons.qrCode,
                  title: l10n.connectionsQrUnavailableTitle,
                  message: l10n.connectionsQrUnavailableBody,
                ),
                const SizedBox(height: Spacings.md),
                AppButton(
                  label: l10n.connectionsRetry,
                  onPressed: _ensureCode,
                ),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(Spacings.md),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: Radii.dialog,
                    border: Border.all(
                      color: BorderColors.subtle,
                      width: BorderWidths.thin,
                    ),
                  ),
                  child: Semantics(
                    label: l10n.connectionsMyQr,
                    image: true,
                    child: QrImageView(
                      data: UserCode.qrPayload(code),
                      size: 216,
                      backgroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: Spacings.lg),
                SelectableText(
                  UserCode.format(code),
                  style: TextStyles.inviteCode,
                ),
                const SizedBox(height: Spacings.xs),
                Text(
                  l10n.connectionsQrBody,
                  style: TextStyles.footnote,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: Spacings.xl),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: AppButton(
                        key: const ValueKey<String>('my-qr-copy'),
                        label: l10n.connectionsCopyCode,
                        icon: AppIcons.copy,
                        variant: AppButtonVariant.secondary,
                        onPressed: () => _copy(UserCode.format(code)),
                      ),
                    ),
                    const SizedBox(width: Spacings.sm),
                    Expanded(
                      child: AppButton(
                        key: const ValueKey<String>('my-qr-share'),
                        label: l10n.connectionsShareCode,
                        icon: AppIcons.share,
                        variant: AppButtonVariant.primary,
                        onPressed: () => _share(UserCode.format(code)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}

class _ConnectionScanSheet extends StatefulWidget {
  const _ConnectionScanSheet({required this.controller});

  final ConnectionsController controller;

  @override
  State<_ConnectionScanSheet> createState() => _ConnectionScanSheetState();
}

class _ConnectionScanSheetState extends State<_ConnectionScanSheet>
    with WidgetsBindingObserver {
  late final MobileScannerController _scanner;
  bool _cameraReady = false;
  bool _complete = false;
  bool _invalid = false;
  bool _loading = false;
  bool _lookupError = false;

  @override
  void initState() {
    super.initState();
    _scanner = MobileScannerController(
      formats: const <BarcodeFormat>[BarcodeFormat.qrCode],
    );
    _scanner.addListener(_onScannerState);
    WidgetsBinding.instance.addObserver(this);
  }

  void _onScannerState() {
    if (_cameraReady) return;
    if (_scanner.value.error != null) {
      setState(() => _cameraReady = true);
      return;
    }
    if (_scanner.value.isInitialized && _scanner.value.isRunning) {
      Future<void>.delayed(const Duration(milliseconds: 500), () {
        if (mounted && !_cameraReady) {
          setState(() => _cameraReady = true);
        }
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_scanner.value.hasCameraPermission || _complete) return;
    if (state == AppLifecycleState.resumed &&
        !_loading &&
        !_invalid &&
        !_lookupError) {
      unawaited(_scanner.start());
    } else {
      unawaited(_scanner.stop());
    }
  }

  Future<void> _detect(BarcodeCapture capture) async {
    if (_complete || _loading || _lookupError || _invalid || !_cameraReady) {
      return;
    }
    for (final Barcode barcode in capture.barcodes) {
      final String? raw = barcode.rawValue?.trim();
      if (raw == null || raw.isEmpty) continue;
      final String? normalized = UserCode.fromScan(raw);
      if (normalized == null) {
        if (!_invalid) setState(() => _invalid = true);
        continue;
      }
      setState(() => _loading = true);
      await _scanner.stop();
      try {
        final ConnectionUser? user = await widget.controller.lookupCode(
          normalized,
        );
        if (!mounted) return;
        if (user == null) {
          setState(() {
            _invalid = true;
            _loading = false;
          });
        } else {
          _complete = true;
          Navigator.of(context).pop(user);
        }
      } on Object catch (_) {
        if (mounted) {
          setState(() {
            _lookupError = true;
            _loading = false;
          });
        }
      }
      break;
    }
  }

  Future<void> _retryScan() async {
    setState(() {
      _lookupError = false;
      _invalid = false;
      _cameraReady = false;
    });
    try {
      await _scanner.start();
    } on Object catch (_) {
      if (mounted) setState(() => _lookupError = true);
    }
  }

  @override
  void dispose() {
    _scanner.removeListener(_onScannerState);
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_scanner.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        Spacings.xl,
        Spacings.sm,
        Spacings.xl,
        Spacings.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(Spacings.xxs),
            decoration: BoxDecoration(
              borderRadius: Radii.dialog,
              border: Border.all(
                color: BorderColors.subtle,
                width: BorderWidths.thin,
              ),
            ),
            child: ClipRRect(
              borderRadius: const BorderRadius.all(
                Radius.circular(Radii.lg - Spacings.xxs),
              ),
              child: AspectRatio(
                aspectRatio: 1,
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    MobileScanner(
                      controller: _scanner,
                      onDetect: _detect,
                      placeholderBuilder: (_) => const _QrScannerSkeleton(),
                      errorBuilder: (BuildContext context, _) => Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(Spacings.lg),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              EmptyState(
                                icon: AppIcons.scan,
                                title: l10n.connectionsCameraErrorTitle,
                                message: l10n.connectionsCameraErrorBody,
                              ),
                              const SizedBox(height: Spacings.md),
                              AppButton(
                                label: l10n.connectionsRetry,
                                expand: false,
                                small: true,
                                onPressed: _retryScan,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    IgnorePointer(
                      ignoring: _cameraReady,
                      child: AnimatedOpacity(
                        opacity: _cameraReady ? 0.0 : 1.0,
                        duration: MotionDurations.normal,
                        curve: MotionCurves.standard,
                        child: const _QrScannerSkeleton(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: Spacings.lg),
          if (_loading) ...<Widget>[
            const LoadingIndicator(),
            const SizedBox(height: Spacings.md),
          ],
          if (_lookupError) ...<Widget>[
            Text(
              l10n.connectionsLoadErrorTitle,
              style: TextStyles.footnote.copyWith(color: TextColors.danger),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: Spacings.xs),
          ],
          if (_lookupError || _invalid) ...<Widget>[
            AppButton(
              label: l10n.connectionsRetry,
              variant: AppButtonVariant.text,
              expand: false,
              small: true,
              onPressed: _retryScan,
            ),
            const SizedBox(height: Spacings.xs),
          ],
          Text(
            _invalid ? l10n.connectionsInvalidQr : l10n.connectionsScanBody,
            style: TextStyles.footnote.copyWith(
              color: _invalid ? TextColors.danger : TextColors.secondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _QrScannerSkeleton extends StatefulWidget {
  const _QrScannerSkeleton();

  @override
  State<_QrScannerSkeleton> createState() => _QrScannerSkeletonState();
}

class _QrScannerSkeletonState extends State<_QrScannerSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _animation = Tween<double>(
      begin: 0.25,
      end: 0.55,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
    _controller.repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);
    return ColoredBox(
      color: BackgroundColors.grouped,
      child: SizedBox.expand(
        child: disableAnimations
            ? ColoredBox(
                color: BorderColors.subtle.withValues(alpha: 0.4),
                child: const Center(
                  child: AppIcon(
                    AppIcons.qrCode,
                    size: 96,
                    color: TextColors.tertiary,
                  ),
                ),
              )
            : AnimatedBuilder(
                animation: _animation,
                builder: (BuildContext context, _) => ColoredBox(
                  color: BorderColors.subtle.withValues(
                    alpha: _animation.value,
                  ),
                  child: Center(
                    child: AppIcon(
                      AppIcons.qrCode,
                      size: 96,
                      color: TextColors.tertiary.withValues(
                        alpha: 0.4 + _animation.value * 0.5,
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
