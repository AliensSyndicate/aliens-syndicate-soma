import 'package:flutter/material.dart';

import '../core/design/tokens.dart';
import '../core/l10n/l10n.dart';
import '../features/auth/splash_screen.dart';
import '../features/auth/verify_email_screen.dart';
import '../features/auth/welcome_screen.dart';
import '../features/circles/create_circle_screen.dart';
import '../features/home/home_shell.dart';
import '../features/onboarding/profile_flow.dart';
import '../features/session/session_controller.dart';
import '../shared/widgets/app_dialog.dart';
import 'app_scope.dart';

class AppRoot extends StatelessWidget {
  const AppRoot({super.key});

  @override
  Widget build(BuildContext context) {
    final SessionController session = context.services.session;
    return ListenableBuilder(
      listenable: session,
      builder: (BuildContext context, _) {
        if (session.showExpiredNotice) {
          WidgetsBinding.instance.addPostFrameCallback((_) async {
            session.acknowledgeExpiredNotice();
            final AppLocalizations l10n = context.l10n;
            await showInfoDialog(
              context,
              title: l10n.sessionExpiredTitle,
              message: l10n.errorSessionExpired,
              okLabel: l10n.actionOk,
            );
          });
        }
        final Widget child = switch (session.stage) {
          SessionStage.loading => const SplashScreen(),
          SessionStage.signedOut => const WelcomeScreen(),
          SessionStage.verifyEmail => const VerifyEmailScreen(),
          SessionStage.profile => const ProfileFlow(),
          SessionStage.circle => const CreateCircleScreen(onboarding: true),
          SessionStage.ready => const HomeShell(),
        };
        return AnimatedSwitcher(
          duration: MotionDurations.normal,
          switchInCurve: MotionCurves.enter,
          switchOutCurve: MotionCurves.exit,
          child: KeyedSubtree(key: ValueKey<SessionStage>(session.stage), child: child),
        );
      },
    );
  }
}
