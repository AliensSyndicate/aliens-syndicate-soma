import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/error_messages.dart';
import '../../core/l10n/l10n.dart';
import '../../domain/plus/group_billing.dart';
import '../../domain/plus/group_subscription.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_list_tile.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/feedback_views.dart';

/// "Assinaturas Plus": os grupos que a pessoa paga, inclusive os inativos (que
/// somem da lista de grupos) para ela poder regularizar o pagamento.
class SubscriptionsScreen extends StatelessWidget {
  const SubscriptionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final MaterialLocalizations dates = MaterialLocalizations.of(context);
    final DateTime now = DateTime.now();
    final plus = context.services.plus;
    return Scaffold(
      backgroundColor: BackgroundColors.grouped,
      appBar: AppTopBar(title: l10n.subscriptionsTitle),
      body: StreamBuilder<List<GroupSubscription>>(
        stream: plus.watchOwned(),
        builder: (BuildContext context, AsyncSnapshot<List<GroupSubscription>> snap) {
          final List<GroupSubscription> subs =
              snap.data ?? const <GroupSubscription>[];
          return ListView(
            padding: EdgeInsets.only(
              bottom: MediaQuery.paddingOf(context).bottom + Spacings.xl,
            ),
            children: <Widget>[
              if (subs.isEmpty)
                Padding(
                  padding: Paddings.screenAll,
                  child: Text(
                    l10n.subscriptionsEmpty,
                    key: const ValueKey<String>('subscriptions-empty'),
                    style: TextStyles.footnote,
                  ),
                ),
              for (final GroupSubscription s in subs)
                AppListTile(
                  key: ValueKey<String>('subscription-${s.groupId}'),
                  leadingIcon: AppIcons.group,
                  title: s.groupName ?? l10n.subscriptionUnnamed,
                  subtitle: switch (s.statusAt(now)) {
                    GroupAccessStatus.active => l10n.subscriptionActive(
                      s.maxMembers,
                      dates.formatMediumDate(s.paidThrough),
                    ),
                    GroupAccessStatus.inactive when s.ended =>
                      l10n.subscriptionEnded(
                        dates.formatMediumDate(s.deleteAfter),
                      ),
                    GroupAccessStatus.inactive => l10n.subscriptionInactive(
                      dates.formatMediumDate(s.deleteAfter),
                    ),
                    GroupAccessStatus.deleted => l10n.subscriptionDeleted,
                  },
                ),
              if (plus.available)
                Padding(
                  padding: Paddings.screenAll,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      AppButton(
                        key: const ValueKey<String>('subscriptions-manage'),
                        label: l10n.plusManage,
                        variant: AppButtonVariant.secondary,
                        onPressed: plus.manage,
                      ),
                      const SizedBox(height: Spacings.sm),
                      AppButton(
                        key: const ValueKey<String>('subscriptions-restore'),
                        label: l10n.plusRestore,
                        variant: AppButtonVariant.secondary,
                        onPressed: () async {
                          try {
                            await plus.restore();
                            if (context.mounted) {
                              showAppSnack(context, l10n.plusRestored);
                            }
                          } on Object catch (e) {
                            if (context.mounted) {
                              showAppSnack(context, l10n.errorMessage(e));
                            }
                          }
                        },
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
