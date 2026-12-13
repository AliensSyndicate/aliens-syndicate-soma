import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/error_messages.dart';
import '../../core/l10n/l10n.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/brand_mark.dart';
import '../../shared/widgets/feedback_views.dart';
import '../../shared/widgets/glow_background.dart';
import '../session/session_controller.dart';

class _Slide {
  const _Slide(this.icon, this.title, this.body);

  final AppIconData icon;
  final String title;
  final String body;
}

/// First screen for signed-out people: value carousel and sign-in options.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final PageController _pages = PageController();
  Timer? _timer;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(MotionDurations.carouselAutoAdvance, (_) {
      if (!_pages.hasClients) return;
      final int next = (_page + 1) % 3;
      _pages.animateToPage(
        next,
        duration: MotionDurations.slow,
        curve: MotionCurves.standard,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SessionController session = context.services.session;
    final List<_Slide> slides = <_Slide>[
      _Slide(AppIcons.group, l10n.welcomeSlide1Title, l10n.welcomeSlide1Body),
      _Slide(AppIcons.place, l10n.welcomeSlide2Title, l10n.welcomeSlide2Body),
      _Slide(
        AppIcons.security,
        l10n.welcomeSlide3Title,
        l10n.welcomeSlide3Body,
      ),
    ];
    return Scaffold(
      backgroundColor: BackgroundColors.screen,
      body: GlowBackground(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: session,
            builder: (BuildContext context, _) => Column(
              children: <Widget>[
                const SizedBox(height: Spacings.xl),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    const BrandMark(size: Sizes.avatarSm, inverted: true),
                    const SizedBox(width: Spacings.sm),
                    Text(
                      l10n.appName,
                      style: TextStyles.headline.copyWith(
                        color: TextColors.primary,
                      ),
                    ),
                  ],
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _pages,
                    itemCount: slides.length,
                    onPageChanged: (int i) => setState(() => _page = i),
                    itemBuilder: (BuildContext context, int i) =>
                        _SlideView(slide: slides[i]),
                  ),
                ),
                _Dots(count: slides.length, index: _page),
                Padding(
                  padding: Paddings.screenAll,
                  child: Column(
                    children: <Widget>[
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
                        icon: AppIcons.google,
                        variant: AppButtonVariant.google,
                        loading: session.busy,
                        onPressed: session.signInWithGoogle,
                      ),
                      if (session.supportsApple) ...<Widget>[
                        const SizedBox(height: Spacings.md),
                        AppButton(
                          key: const ValueKey<String>('sign-in-apple'),
                          label: l10n.continueWithApple,
                          icon: AppIcons.apple,
                          variant: AppButtonVariant.apple,
                          onPressed: session.busy
                              ? null
                              : session.signInWithApple,
                        ),
                      ],
                      const SizedBox(height: Spacings.lg),
                      Text(
                        l10n.welcomeTerms,
                        textAlign: TextAlign.center,
                        style: TextStyles.caption.copyWith(
                          color: TextColors.tertiary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SlideView extends StatelessWidget {
  const _SlideView({required this.slide});

  final _Slide slide;

  @override
  Widget build(BuildContext context) => Padding(
    padding: Paddings.screenAll,
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Container(
          width: Heights.welcomeIllustration * 0.6,
          height: Heights.welcomeIllustration * 0.6,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: BackgroundColors.surface.withValues(
              alpha: Opacities.subtleOverlay * 2,
            ),
          ),
          child: Center(
            child: AppIcon(
              slide.icon,
              size: IconSizes.xxl * 1.5,
              color: TextColors.brand,
            ),
          ),
        ),
        const SizedBox(height: Spacings.xl),
        Text(
          slide.title,
          textAlign: TextAlign.center,
          style: TextStyles.headline.copyWith(color: TextColors.primary),
        ),
        const SizedBox(height: Spacings.sm),
        Text(
          slide.body,
          textAlign: TextAlign.center,
          style: TextStyles.body.copyWith(color: TextColors.secondary),
        ),
      ],
    ),
  );
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: Heights.carouselDots,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        for (int i = 0; i < count; i++)
          AnimatedContainer(
            duration: MotionDurations.fast,
            margin: const EdgeInsets.symmetric(horizontal: Spacings.xxs),
            width: i == index ? Sizes.carouselDotActive : Sizes.carouselDot,
            height: Sizes.carouselDot,
            decoration: BoxDecoration(
              borderRadius: Radii.handle,
              color: i == index
                  ? BackgroundColors.surface
                  : BackgroundColors.surface.withValues(
                      alpha: Opacities.disabled,
                    ),
            ),
          ),
      ],
    ),
  );
}
