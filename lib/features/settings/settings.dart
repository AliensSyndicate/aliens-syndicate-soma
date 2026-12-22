import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../design/ui.dart';
import '../auth/account.dart';
import '../auth/forms.dart';
import '../finance/data/store.dart';
import '../finance/domain/money.dart';

const privacyPolicyUrl = 'https://alienssyndicate.com/apps/soma/policy';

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

    void open(String title, Widget child) {
      // A sheet atual fecha antes, então a próxima usa o contexto do Navigator.
      final host = Navigator.of(context).context;
      Navigator.pop(context);
      sheet(host, title: title, child: child);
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
        outlineAction(
          onPressed: () => open(S.loginEmail, EmailForm(account!)),
          title: S.loginEmail,
        ),
      ] else ...[
        textAction(onPressed: () => auth(null), title: S.logout),
        textAction(
          onPressed: () =>
              open(S.deleteAccount, DeleteAccountForm(account!, sync!, store)),
          title: S.deleteAccount,
          destructive: true,
        ),
      ],
      textAction(
        onPressed: () => launchUrl(
          Uri.parse(privacyPolicyUrl),
          mode: LaunchMode.externalApplication,
        ),
        title: S.privacy,
      ),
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
