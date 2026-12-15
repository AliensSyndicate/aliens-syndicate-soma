import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/error_messages.dart';
import '../../core/l10n/l10n.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/feedback_views.dart';
import '../session/session_controller.dart';

class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen>
    with WidgetsBindingObserver {
  static const int _resendCooldownSeconds = 60;
  static const Duration _autoCheckInterval = Duration(seconds: 4);

  Timer? _cooldownTimer;
  Timer? _pollTimer;
  int _cooldown = 0;
  String? _statusMessage;
  bool _statusIsWarning = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pollTimer = Timer.periodic(_autoCheckInterval, (_) => _silentCheck());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    _cooldownTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_silentCheck());
    }
  }

  Future<void> _silentCheck() async {
    if (!mounted) return;
    await context.services.session.checkEmailVerifiedSilently();
  }

  void _startCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _cooldown = _resendCooldownSeconds);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (Timer t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_cooldown <= 1) {
        t.cancel();
        setState(() => _cooldown = 0);
      } else {
        setState(() => _cooldown -= 1);
      }
    });
  }

  Future<void> _checkVerified(SessionController session) async {
    final AppLocalizations l10n = context.l10n;
    setState(() => _statusMessage = null);
    final bool verified = await session.checkEmailVerified();
    if (!mounted) return;
    if (!verified && session.error == null) {
      setState(() {
        _statusMessage = l10n.verifyEmailNotYet;
        _statusIsWarning = true;
      });
    }
  }

  Future<void> _resend(SessionController session) async {
    final AppLocalizations l10n = context.l10n;
    setState(() => _statusMessage = null);
    final bool ok = await session.sendEmailVerification();
    if (!mounted) return;
    if (ok) {
      _startCooldown();
      setState(() {
        _statusMessage = l10n.verifyEmailResent;
        _statusIsWarning = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SessionController session = context.services.session;

    return Scaffold(
      backgroundColor: BackgroundColors.screen,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: session,
          builder: (BuildContext context, _) {
            final String email = session.session?.email ?? '';
            return Padding(
              padding: Paddings.screenAll,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const Spacer(),
                  Center(
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.primarySoft,
                      ),
                      child: const Center(
                        child: AppIcon(
                          AppIcons.email,
                          size: IconSizes.xl,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: Spacings.xl),
                  Text(
                    l10n.verifyEmailTitle,
                    textAlign: TextAlign.center,
                    style: TextStyles.headline,
                  ),
                  const SizedBox(height: Spacings.sm),
                  Text(
                    l10n.verifyEmailBody(email),
                    textAlign: TextAlign.center,
                    style: TextStyles.body.copyWith(
                      color: TextColors.secondary,
                    ),
                  ),
                  const SizedBox(height: Spacings.xl),
                  if (session.error != null) ...<Widget>[
                    ErrorMessage(
                      message: l10n.errorMessage(session.error),
                      onDismiss: session.clearError,
                    ),
                    const SizedBox(height: Spacings.md),
                  ],
                  if (_statusMessage != null) ...<Widget>[
                    Container(
                      padding: Paddings.card,
                      decoration: BoxDecoration(
                        color: (_statusIsWarning
                                ? AppColors.warning
                                : AppColors.success)
                            .withValues(alpha: 0.14),
                        borderRadius: Radii.card,
                      ),
                      child: Text(
                        _statusMessage!,
                        textAlign: TextAlign.center,
                        style: TextStyles.footnote.copyWith(
                          color: TextColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: Spacings.md),
                  ],
                  const Spacer(),
                  AppButton(
                    key: const ValueKey<String>('verify-email-check'),
                    label: l10n.verifyEmailCheckAction,
                    variant: AppButtonVariant.primary,
                    loading: session.busy,
                    onPressed: () => _checkVerified(session),
                  ),
                  const SizedBox(height: Spacings.sm),
                  AppButton(
                    key: const ValueKey<String>('verify-email-resend'),
                    label: _cooldown > 0
                        ? l10n.verifyEmailResendCooldown(_cooldown)
                        : l10n.verifyEmailResend,
                    variant: AppButtonVariant.secondary,
                    onPressed: session.busy || _cooldown > 0
                        ? null
                        : () => _resend(session),
                  ),
                  const SizedBox(height: Spacings.sm),
                  AppButton(
                    key: const ValueKey<String>('verify-email-sign-out'),
                    label: l10n.verifyEmailUseAnother,
                    variant: AppButtonVariant.text,
                    onPressed: session.busy ? null : session.signOut,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
