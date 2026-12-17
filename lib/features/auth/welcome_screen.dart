import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/error_messages.dart';
import '../../core/l10n/l10n.dart';
import '../../core/navigation/app_routes.dart';
import '../../data/models/auth_session.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/feedback_views.dart';
import '../../shared/widgets/system_bars.dart';
import '../session/session_controller.dart';
import 'legal_document_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  static const String _brandAsset = 'assets/images/brand.svg';
  static const String _mapBackgroundAsset = 'assets/images/login_map_bg.png';
  static const double _brandHeight = 68;
  static const double _frostBlurSigma = 3.5;

  // Máscara vertical que faz o esmaecer suave do mapa nítido (topo) para o fosco (base).
  static const LinearGradient _blurMaskGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: <double>[0.0, 0.30, 0.56, 1.0],
    colors: <Color>[
      Colors.transparent,
      Colors.transparent,
      Colors.white,
      Colors.white,
    ],
  );

  // Véu fosco claro para manter leitura sem esconder o mapa ao fundo.
  static const LinearGradient _frostVeilGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: <double>[0.0, 0.32, 0.58, 1.0],
    colors: <Color>[
      Color(0x00F2F2F2),
      Color(0x00F2F2F2),
      Color(0x88F2F2F2),
      Color(0xE6F2F2F2),
    ],
  );

  void _openEmailAuth(BuildContext context) {
    context.services.session.clearError();
    Navigator.of(context).pushNamed(AppRoutes.emailAuth);
  }

  void _openLegal(
    BuildContext context, {
    required String title,
    required String url,
  }) {
    Navigator.of(context).pushNamed(
      AppRoutes.legalDocument,
      arguments: LegalDocumentArgs(title: title, url: url),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SessionController session = context.services.session;

    return SystemBars.transparent(
      child: Scaffold(
        backgroundColor: BackgroundColors.screen,
        extendBody: true,
        extendBodyBehindAppBar: true,
        body: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            ColorFiltered(
              colorFilter: MapTokens.welcomeTone,
              child: Image.asset(
                _mapBackgroundAsset,
                fit: BoxFit.cover,
                alignment: Alignment.center,
              ),
            ),
            ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (Rect bounds) =>
                  _blurMaskGradient.createShader(bounds),
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(
                  sigmaX: _frostBlurSigma,
                  sigmaY: _frostBlurSigma,
                  tileMode: TileMode.mirror,
                ),
                child: ColorFiltered(
                  colorFilter: MapTokens.welcomeTone,
                  child: Image.asset(
                    _mapBackgroundAsset,
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                  ),
                ),
              ),
            ),
            const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(gradient: _frostVeilGradient),
              ),
            ),
            SafeArea(
              child: ListenableBuilder(
                listenable: session,
                builder: (BuildContext context, _) => Padding(
                  padding: Paddings.screenAll,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const Spacer(),
                      Center(
                        child: SvgPicture.asset(
                          _brandAsset,
                          height: _brandHeight,
                          semanticsLabel: l10n.appName,
                        ),
                      ),
                      const SizedBox(height: Spacings.md),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Spacings.md,
                        ),
                        child: Text(
                          l10n.welcomeTagline,
                          textAlign: TextAlign.center,
                          style: TextStyles.body.copyWith(
                            color: TextColors.secondary,
                          ),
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
                      AppButton(
                        key: const ValueKey<String>('sign-in-google'),
                        label: l10n.continueWithGoogle,
                        variant: AppButtonVariant.google,
                        loading:
                            session.busy &&
                            session.busyProvider == AuthProvider.google,
                        onPressed: session.busy
                            ? null
                            : session.signInWithGoogle,
                      ),
                      if (session.supportsApple) ...<Widget>[
                        const SizedBox(height: Spacings.sm),
                        AppButton(
                          key: const ValueKey<String>('sign-in-apple'),
                          label: l10n.continueWithApple,
                          variant: AppButtonVariant.apple,
                          loading:
                              session.busy &&
                              session.busyProvider == AuthProvider.apple,
                          onPressed: session.busy
                              ? null
                              : session.signInWithApple,
                        ),
                      ],
                      const SizedBox(height: Spacings.md),
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Text(
                            l10n.orTryWithEmailPrefix,
                            style: TextStyles.footnote.copyWith(
                              color: TextColors.secondary,
                            ),
                          ),
                          GestureDetector(
                            key: const ValueKey<String>('open-email-auth'),
                            behavior: HitTestBehavior.opaque,
                            onTap: session.busy
                                ? null
                                : () => _openEmailAuth(context),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: Spacings.xxs,
                                vertical: Spacings.xs,
                              ),
                              child: Text(
                                l10n.orTryWithEmailHighlight,
                                style: TextStyles.footnote.copyWith(
                                  color: TextColors.brand,
                                  fontWeight: FontWeights.semibold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: Spacings.md),
                      _LegalFooter(
                        prefix: l10n.welcomeTermsPrefix.trim(),
                        termsLabel: l10n.termsOfUse,
                        connector: l10n.welcomeTermsAnd.trim(),
                        privacyLabel: l10n.privacyPolicy,
                        onTermsTap: () => _openLegal(
                          context,
                          title: l10n.termsOfUse,
                          url: LegalUrls.terms,
                        ),
                        onPrivacyTap: () => _openLegal(
                          context,
                          title: l10n.privacyPolicy,
                          url: LegalUrls.privacy,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegalFooter extends StatelessWidget {
  const _LegalFooter({
    required this.prefix,
    required this.termsLabel,
    required this.connector,
    required this.privacyLabel,
    required this.onTermsTap,
    required this.onPrivacyTap,
  });

  final String prefix;
  final String termsLabel;
  final String connector;
  final String privacyLabel;
  final VoidCallback onTermsTap;
  final VoidCallback onPrivacyTap;

  @override
  Widget build(BuildContext context) {
    final TextStyle baseStyle = TextStyles.caption.copyWith(
      color: TextColors.secondary,
    );
    final TextStyle linkStyle = TextStyles.caption.copyWith(
      color: TextColors.primary,
      fontWeight: FontWeights.semibold,
      decoration: TextDecoration.underline,
      decorationColor: TextColors.primary,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(prefix, textAlign: TextAlign.center, style: baseStyle),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            GestureDetector(
              key: const ValueKey<String>('open-terms'),
              behavior: HitTestBehavior.opaque,
              onTap: onTermsTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Spacings.xs,
                  vertical: Spacings.xs,
                ),
                child: Text(termsLabel, style: linkStyle),
              ),
            ),
            Text(connector, style: baseStyle),
            GestureDetector(
              key: const ValueKey<String>('open-privacy'),
              behavior: HitTestBehavior.opaque,
              onTap: onPrivacyTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Spacings.xs,
                  vertical: Spacings.xs,
                ),
                child: Text(privacyLabel, style: linkStyle),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
