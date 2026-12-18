import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/l10n.dart';
import '../../core/navigation/app_routes.dart';
import '../../data/models/group.dart';
import '../../domain/plus/group_billing.dart';
import '../../domain/plus/group_subscription.dart';
import '../../domain/plus/plus_plans.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/section_header.dart';
import 'plus_controller.dart';
import 'plus_upsell_sheet.dart';

/// Situação Plus do grupo, na página do grupo: vira Plus (grupo comum) ou mostra
/// faixa, vencimento e avisos de cobrança (grupo Plus).
class PlusGroupSection extends StatelessWidget {
  const PlusGroupSection({super.key, required this.group, required this.sub});

  final Group group;
  final GroupSubscription? sub;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final PlusController plus = context.services.plus;
    final GroupSubscription? s = sub;
    final bool payer = s != null && s.isPayer(context.services.groups.uid);
    final MaterialLocalizations dates = MaterialLocalizations.of(context);
    final DateTime now = DateTime.now();

    // Grupo comum: convite para virar Plus (só se a loja estiver disponível).
    if (s == null) {
      if (!plus.available) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(left: Spacings.lg),
            child: SectionHeader(l10n.plusTitle),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Spacings.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(l10n.plusCommonGroupBody, style: TextStyles.bodySecondary),
                const SizedBox(height: Spacings.sm),
                AppButton(
                  key: const ValueKey<String>('group-make-plus'),
                  label: l10n.plusMakeTitle,
                  variant: AppButtonVariant.secondary,
                  onPressed: () => showPlusSheet(context, group: group),
                ),
              ],
            ),
          ),
        ],
      );
    }

    final bool canGrow = PlusPlans.nextAbove(s.maxMembers) != null;
    final String? warning = s.billingIssue
        ? l10n.plusBillingIssue(dates.formatMediumDate(s.activeUntil))
        : s.cancelledVoluntarily
        ? l10n.plusCancelledUntil(dates.formatMediumDate(s.activeUntil))
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(left: Spacings.lg),
          child: SectionHeader(l10n.plusTitle),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Spacings.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                l10n.plusGroupSummary(
                  s.maxMembers,
                  dates.formatMediumDate(s.paidThrough),
                ),
                key: const ValueKey<String>('plus-summary'),
                style: TextStyles.body,
              ),
              if (warning != null && payer && s.statusAt(now) == GroupAccessStatus.active)
                Padding(
                  padding: const EdgeInsets.only(top: Spacings.xs),
                  child: Text(
                    warning,
                    key: const ValueKey<String>('plus-warning'),
                    style: TextStyles.footnote.copyWith(color: TextColors.danger),
                  ),
                ),
              if (s.statusAt(now) == GroupAccessStatus.active)
                AppButton(
                  key: const ValueKey<String>('group-trip'),
                  label: context.services.trips.active == null
                      ? l10n.tripOpen
                      : l10n.tripOpenActive(context.services.trips.active!.name),
                  variant: AppButtonVariant.text,
                  small: true,
                  onPressed: () =>
                      Navigator.of(context).pushNamed(AppRoutes.trip),
                ),
              if (s.statusAt(now) == GroupAccessStatus.active)
                AppButton(
                  key: const ValueKey<String>('group-schedule'),
                  label: l10n.scheduleOpen,
                  variant: AppButtonVariant.text,
                  small: true,
                  onPressed: () => Navigator.of(context).pushNamed(
                    AppRoutes.schedule,
                    arguments: group.id,
                  ),
                ),
              if (!payer)
                Padding(
                  padding: const EdgeInsets.only(top: Spacings.xs),
                  child: Text(l10n.plusAskPayer, style: TextStyles.footnote),
                ),
              if (payer) ...<Widget>[
                const SizedBox(height: Spacings.sm),
                Row(
                  children: <Widget>[
                    if (canGrow)
                      Expanded(
                        child: AppButton(
                          key: const ValueKey<String>('group-upgrade-plus'),
                          label: l10n.plusUpgradeTitle,
                          variant: AppButtonVariant.secondary,
                          small: true,
                          onPressed: () => showPlusSheet(
                            context,
                            group: group,
                            subscription: s,
                          ),
                        ),
                      ),
                    if (canGrow) const SizedBox(width: Spacings.sm),
                    Expanded(
                      child: AppButton(
                        key: const ValueKey<String>('group-manage-plus'),
                        label: l10n.plusManage,
                        variant: AppButtonVariant.secondary,
                        small: true,
                        onPressed: plus.manage,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
