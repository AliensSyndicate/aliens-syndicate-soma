import 'package:flutter/material.dart';

import '../../design/ui.dart';
import '../auth/account.dart';
import '../finance/data/store.dart';
import '../finance/domain/money.dart';

class Settings extends StatelessWidget {
  final Store store;
  final Sync? sync;
  final Account? account;
  final String currency;
  final ValueChanged<String> changeCurrency;
  const Settings(
    this.store,
    this.sync,
    this.account,
    this.currency,
    this.changeCurrency, {
    super.key,
  });
  @override
  Widget build(BuildContext context) {
    final user = sync?.user;
    Future<void> auth(bool? apple) async {
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      try {
        if (apple == null) {
          await account!.logout();
        } else {
          await account!.login(apple);
        }
      } catch (_) {
        if (messenger.mounted) {
          showMessage(messenger, S.loginError);
        }
      }
    }

    return stack([
      if (user != null) ...[
        heading(user.displayName ?? user.email ?? S.settings),
        label(context, user.email ?? ''),
        label(context, S.sync[store.status.index]),
      ],
      select(S.currency, currency, currencyOptions, (v) {
        changeCurrency(v);
        Navigator.pop(context);
      }),
      if (account == null)
        label(context, S.cloudError)
      else if (user == null) ...[
        label(context, S.local),
        label(context, S.authHint),
        primary(S.loginGoogle, () => auth(false)),
        if (const bool.fromEnvironment("APPLE_LOGIN"))
          outlineAction(onPressed: () => auth(true), title: S.loginApple),
      ] else
        textAction(onPressed: () => auth(null), title: S.logout),
    ]);
  }
}

Future<void> resolve(BuildContext context, Sync sync) async {
  final choice = await sheet<Resolution>(
    context,
    title: S.sync.last,
    child: stack([
      const AppText(S.chooseVersion),
      for (final r in Resolution.values)
        if (const bool.fromEnvironment("APPLE_LOGIN"))
          outlineAction(
            onPressed: () => Navigator.pop(context, r),
            title: r == Resolution.device ? S.device : S.remote,
          ),
    ]),
  );
  if (choice != null &&
      context.mounted &&
      await confirm(context, S.syncConfirm)) {
    await sync.run(choice);
  }
}
