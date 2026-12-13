import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/l10n.dart';
import '../../core/utils/geo.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/system_bars.dart';
import 'safety_controller.dart';

/// Hold the button to start a countdown; when it ends the SOS goes to every
/// circle and an SMS draft opens for the emergency contacts.
class SosScreen extends StatefulWidget {
  const SosScreen({super.key});

  @override
  State<SosScreen> createState() => _SosScreenState();
}

class _SosScreenState extends State<SosScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _hold = AnimationController(
    vsync: this,
    duration: MotionDurations.sosHold,
  )..addStatusListener(_onHold);

  void _onHold(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      context.services.safety.startCountdown(smsBody: _smsBody);
      _hold.reset();
    }
  }

  String _smsBody(GeoCoordinate? at) {
    final AppLocalizations l10n = context.l10n;
    final String name = context.services.session.user?.firstName ?? '';
    return at == null
        ? l10n.sosSmsNoLocation(name)
        : l10n.sosSms(
            name,
            'https://maps.google.com/?q=${at.latitude},${at.longitude}',
          );
  }

  @override
  void dispose() {
    _hold.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SafetyController safety = context.services.safety;
    return ListenableBuilder(
      listenable: safety,
      builder: (BuildContext context, _) {
        final SosPhase phase = safety.phase;
        return SystemBars(
          color: phase == SosPhase.idle
              ? BackgroundColors.screen
              : BackgroundColors.sos,
          child: Scaffold(
            backgroundColor: phase == SosPhase.idle
                ? BackgroundColors.screen
                : BackgroundColors.sos,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              leading: IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: AppIcon(
                  AppIcons.close,
                  color: phase == SosPhase.idle
                      ? TextColors.primary
                      : TextColors.inverse,
                ),
              ),
            ),
            body: SafeArea(
              child: Padding(
                padding: Paddings.screenAll,
                child: Column(
                  children: <Widget>[
                    Text(
                      switch (phase) {
                        SosPhase.idle => l10n.sosHoldTitle,
                        SosPhase.countingDown => l10n.sosCountdownTitle,
                        SosPhase.sent => l10n.sosSentTitle,
                      },
                      style: TextStyles.headline.copyWith(
                        color: phase == SosPhase.idle
                            ? TextColors.primary
                            : TextColors.inverse,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: Spacings.sm),
                    Text(
                      switch (phase) {
                        SosPhase.idle => l10n.sosHoldBody,
                        SosPhase.countingDown => l10n.sosCountdownBody,
                        SosPhase.sent => l10n.sosSentBody,
                      },
                      style: TextStyles.body.copyWith(
                        color: phase == SosPhase.idle
                            ? TextColors.secondary
                            : TextColors.inverse,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const Spacer(),
                    if (phase == SosPhase.idle)
                      GestureDetector(
                        key: const ValueKey<String>('sos-hold'),
                        onTapDown: (_) => _hold.forward(),
                        onTapUp: (_) => _hold.reverse(),
                        onTapCancel: _hold.reverse,
                        child: AnimatedBuilder(
                          animation: _hold,
                          builder: (BuildContext context, _) => SizedBox.square(
                            dimension: Heights.sosButton,
                            child: Stack(
                              fit: StackFit.expand,
                              children: <Widget>[
                                CircularProgressIndicator(
                                  value: _hold.value,
                                  strokeWidth: Sizes.loaderStroke * 2,
                                  color: AppColors.dangerPressed,
                                  backgroundColor: AppColors.dangerSoft,
                                ),
                                Padding(
                                  padding: Paddings.card,
                                  child: DecoratedBox(
                                    decoration: const BoxDecoration(
                                      color: BackgroundColors.sos,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Center(
                                      child: Text(
                                        l10n.sos,
                                        style: TextStyles.display.copyWith(
                                          color: TextColors.inverse,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    else if (phase == SosPhase.countingDown)
                      Text(
                        '${safety.remainingSeconds}',
                        style: TextStyles.countdown,
                      )
                    else
                      const AppIcon(
                        AppIcons.checkCircle,
                        size: IconSizes.xxl * 2,
                        color: TextColors.inverse,
                      ),
                    const Spacer(),
                    if (phase == SosPhase.countingDown) ...<Widget>[
                      AppButton(
                        label: l10n.sosSendNow,
                        variant: AppButtonVariant.onBrand,
                        onPressed: () => safety.sendNow(smsBody: _smsBody),
                      ),
                      const SizedBox(height: Spacings.sm),
                    ],
                    if (phase != SosPhase.idle)
                      AppButton(
                        key: const ValueKey<String>('sos-cancel'),
                        label: phase == SosPhase.sent
                            ? l10n.sosImSafe
                            : l10n.actionCancel,
                        variant: AppButtonVariant.outline,
                        onPressed: safety.cancel,
                      ),
                    if (phase == SosPhase.idle)
                      Text(
                        l10n.sosContactsNote(safety.contacts.length),
                        style: TextStyles.caption,
                        textAlign: TextAlign.center,
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
