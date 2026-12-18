import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/error_messages.dart';
import '../../core/l10n/l10n.dart';
import '../../data/models/group.dart';
import '../../domain/plus/group_subscription.dart';
import '../../domain/plus/plus_plans.dart';
import '../../services/billing/billing_service.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/app_list_tile.dart';
import '../../shared/widgets/feedback_views.dart';
import 'plus_controller.dart';

/// Compra o Plus de [tier] para [groupId] e conta o resultado à pessoa.
/// Devolve `null` quando houve erro ou desistência.
Future<PlusPurchaseResult?> purchasePlus(
  BuildContext context, {
  required String groupId,
  required PlusTier tier,
  GroupSubscription? current,
}) async {
  final AppLocalizations l10n = context.l10n;
  final PlusController plus = context.services.plus;
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  void say(String text) =>
      messenger.showSnackBar(SnackBar(content: Text(text)));
  try {
    final PlusPurchaseResult r = await plus.buy(
      groupId: groupId,
      tier: tier,
      current: current,
    );
    switch (r) {
      case PlusPurchaseResult.confirmed:
        say(l10n.plusConfirmed);
      case PlusPurchaseResult.pending:
        say(l10n.plusPending);
      case PlusPurchaseResult.cancelled:
        return null;
    }
    return r;
  } on Object catch (e) {
    say(l10n.errorMessage(e));
    return null;
  }
}

/// Abre a folha de "Grupo Plus": virar Plus (grupo comum) ou ampliar a faixa.
/// Quem não é o titular de um grupo Plus só vê o aviso para falar com ele.
Future<void> showPlusSheet(
  BuildContext context, {
  required Group group,
  GroupSubscription? subscription,
}) => showAppBottomSheet<void>(
  context,
  title: subscription == null
      ? context.l10n.plusMakeTitle
      : context.l10n.plusUpgradeTitle,
  builder: (_) => _PlusSheet(group: group, subscription: subscription),
);

class _PlusSheet extends StatefulWidget {
  const _PlusSheet({required this.group, required this.subscription});

  final Group group;
  final GroupSubscription? subscription;

  @override
  State<_PlusSheet> createState() => _PlusSheetState();
}

class _PlusSheetState extends State<_PlusSheet> {
  Future<List<PlusOffer>>? _offers;
  int? _selected;
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _offers ??= context.services.plus.offers();
  }

  Future<void> _subscribe(PlusTier tier) async {
    setState(() => _busy = true);
    final NavigatorState nav = Navigator.of(context);
    final PlusPurchaseResult? r = await purchasePlus(
      context,
      groupId: widget.group.id,
      tier: tier,
      current: widget.subscription,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (r != null) nav.pop();
  }

  Future<void> _restore() async {
    final AppLocalizations l10n = context.l10n;
    try {
      await context.services.plus.restore();
      if (mounted) showAppSnack(context, l10n.plusRestored);
    } on Object catch (e) {
      if (mounted) showAppSnack(context, l10n.errorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final PlusController plus = context.services.plus;
    final GroupSubscription? sub = widget.subscription;
    final String? me = context.services.groups.uid;
    final EdgeInsets pad = const EdgeInsets.fromLTRB(
      Spacings.xl,
      Spacings.sm,
      Spacings.xl,
      Spacings.xl,
    );

    // Grupo Plus de outra pessoa: só o titular amplia a faixa.
    if (sub != null && !sub.isPayer(me)) {
      return Padding(
        padding: pad,
        child: Text(
          l10n.plusAskPayer,
          key: const ValueKey<String>('plus-ask-payer'),
          style: TextStyles.body,
        ),
      );
    }

    final List<PlusTier> choices = PlusController.choicesFor(widget.group, sub);
    return SingleChildScrollView(
      padding: pad,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(l10n.plusPayerNote, style: TextStyles.bodySecondary),
          const SizedBox(height: Spacings.md),
          for (final String b in <String>[
            l10n.plusBenefitAdmin,
            l10n.plusBenefitLink,
            l10n.plusBenefitHistory,
            l10n.plusBenefitTrips,
            l10n.plusBenefitSchedule,
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: Spacings.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const AppIcon(AppIcons.check, size: 18, color: TextColors.brand),
                  const SizedBox(width: Spacings.sm),
                  Expanded(child: Text(b, style: TextStyles.body)),
                ],
              ),
            ),
          const SizedBox(height: Spacings.xs),
          Text(l10n.plusComingSoon, style: TextStyles.footnote),
          const SizedBox(height: Spacings.lg),
          if (!plus.available)
            Text(
              l10n.plusUnavailable,
              key: const ValueKey<String>('plus-unavailable'),
              style: TextStyles.bodySecondary,
            )
          else if (choices.isEmpty)
            Text(
              l10n.plusNoLargerPlan,
              key: const ValueKey<String>('plus-no-plan'),
              style: TextStyles.bodySecondary,
            )
          else
            FutureBuilder<List<PlusOffer>>(
              future: _offers,
              builder: (BuildContext context, AsyncSnapshot<List<PlusOffer>> snap) {
                if (snap.hasError) {
                  return Text(
                    l10n.errorMessage(snap.error!),
                    style: TextStyles.bodySecondary,
                  );
                }
                if (!snap.hasData) {
                  return const Padding(
                    padding: EdgeInsets.all(Spacings.lg),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final Map<int, PlusOffer> byTier = <int, PlusOffer>{
                  for (final PlusOffer o in snap.data!) o.tier.maxMembers: o,
                };
                final List<PlusTier> sellable = <PlusTier>[
                  for (final PlusTier t in choices)
                    if (byTier[t.maxMembers] != null) t,
                ];
                if (sellable.isEmpty) {
                  return Text(l10n.plusUnavailable, style: TextStyles.bodySecondary);
                }
                final int chosen = _selected ?? sellable.first.maxMembers;
                final PlusTier tier = sellable.firstWhere(
                  (PlusTier t) => t.maxMembers == chosen,
                  orElse: () => sellable.first,
                );
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (final PlusTier t in sellable)
                      AppListTile(
                        key: ValueKey<String>('plus-tier-${t.maxMembers}'),
                        title: l10n.plusTierPeople(t.maxMembers),
                        subtitle: byTier[t.maxMembers]!.priceLabel == null
                            ? null
                            : l10n.plusPricePerMonth(
                                byTier[t.maxMembers]!.priceLabel!,
                              ),
                        trailing: AppIcon(
                          AppIcons.checkCircle,
                          color: t.maxMembers == tier.maxMembers
                              ? TextColors.brand
                              : BorderColors.strong,
                        ),
                        onTap: _busy
                            ? null
                            : () => setState(() => _selected = t.maxMembers),
                      ),
                    const SizedBox(height: Spacings.lg),
                    AppButton(
                      key: const ValueKey<String>('plus-subscribe'),
                      label: _busy ? l10n.plusConfirming : l10n.plusSubscribe,
                      loading: _busy,
                      onPressed: () => _subscribe(tier),
                    ),
                  ],
                );
              },
            ),
          if (plus.available && sub == null)
            TextButton(
              key: const ValueKey<String>('plus-restore'),
              onPressed: _busy ? null : _restore,
              child: Text(l10n.plusRestore),
            ),
        ],
      ),
    );
  }
}
