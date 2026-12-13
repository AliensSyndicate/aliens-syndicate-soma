import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/error_messages.dart';
import '../../core/l10n/formatters.dart';
import '../../core/l10n/l10n.dart';
import '../../data/models/circle.dart';
import '../../domain/circles/invite_code.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/feedback_views.dart';
import '../../shared/widgets/invite_code_view.dart';
import '../../shared/widgets/step_scaffold.dart';
import '../circles/circle_controller.dart';

/// Shows the active circle's invite code with share, copy and renew actions.
class InviteCodeScreen extends StatefulWidget {
  const InviteCodeScreen({super.key, this.circleId});

  final String? circleId;

  @override
  State<InviteCodeScreen> createState() => _InviteCodeScreenState();
}

class _InviteCodeScreenState extends State<InviteCodeScreen> {
  bool _renewing = false;

  Circle? _circle(CircleController c) => c.circles
      .where((Circle x) => x.id == (widget.circleId ?? c.activeCircle?.id))
      .firstOrNull;

  Future<void> _renew() async {
    setState(() => _renewing = true);
    try {
      await context.services.circles.regenerateInviteCode();
    } on Object catch (e) {
      if (mounted) showAppSnack(context, context.l10n.errorMessage(e));
    } finally {
      if (mounted) setState(() => _renewing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final CircleController circles = context.services.circles;
    return ListenableBuilder(
      listenable: circles,
      builder: (BuildContext context, _) {
        final Circle? circle = _circle(circles);
        if (circle == null) return const SizedBox.shrink();
        final Formatters fmt = Formatters(
          Localizations.localeOf(context),
          l10n,
          context.services.settings.value.distanceUnit,
        );
        final bool expired = circle.inviteCodeExpiresAt.isBefore(
          DateTime.now(),
        );
        final String code = InviteCode.display(circle.inviteCode);
        return StepScaffold(
          title: l10n.inviteTitle(circle.name),
          subtitle: l10n.inviteSubtitle,
          primaryLabel: l10n.shareCode,
          onPrimary: () => context.services.backends.actions.shareText(
            l10n.inviteShareMessage(circle.name, code),
          ),
          secondaryLabel: l10n.actionDone,
          onSecondary: () => Navigator.of(context).pop(),
          child: Column(
            children: <Widget>[
              InviteCodeView(code: circle.inviteCode),
              const SizedBox(height: Spacings.md),
              Text(
                expired
                    ? l10n.inviteExpired
                    : l10n.inviteValidUntil(
                        fmt.date(circle.inviteCodeExpiresAt),
                      ),
                style: TextStyles.caption.copyWith(
                  color: expired ? TextColors.danger : TextColors.tertiary,
                ),
              ),
              const SizedBox(height: Spacings.xl),
              Row(
                children: <Widget>[
                  Expanded(
                    child: AppButton(
                      label: l10n.copyCode,
                      icon: AppIcons.copy,
                      variant: AppButtonVariant.secondary,
                      small: true,
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: code));
                        if (context.mounted)
                          showAppSnack(context, l10n.codeCopied);
                      },
                    ),
                  ),
                  if (circles.isAdmin) ...<Widget>[
                    const SizedBox(width: Spacings.sm),
                    Expanded(
                      child: AppButton(
                        label: l10n.newCode,
                        icon: AppIcons.refresh,
                        variant: AppButtonVariant.secondary,
                        small: true,
                        loading: _renewing,
                        onPressed: _renew,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
