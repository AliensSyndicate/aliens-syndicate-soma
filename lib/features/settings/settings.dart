import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../shopping/cart.dart';
import 'payment_records.dart';
import 'storage.dart';
import 'legal.dart';
import 'info.dart';
import 'settings_page.dart';

import '../../app/biometric_lock.dart';
import '../../design/ui.dart';
import '../auth/account.dart';
import '../auth/forms.dart';
import '../finance/data/store.dart';
import '../finance/domain/money.dart';

class Settings extends StatelessWidget {
  final Store store;
  final CartStore carts;
  final Sync? sync;
  final Account? account;
  final String currency;
  final ValueChanged<String> changeCurrency;
  const Settings(
    this.store,
    this.carts,
    this.sync,
    this.account,
    this.currency,
    this.changeCurrency, {
    super.key,
  });
  @override
  Widget build(BuildContext context) {
    final user = sync?.user;
    void open(String title, Widget child) =>
        openSettingsChild(context, title, child);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: Gap.s),
        _Group('Conta', [
          if (user != null)
            _SettingRow(
              'Perfil',
              Symbols.user,
              () => open('Perfil', _Profile(store, sync!, account!)),
              subtitle: user.email,
            )
          else if (account == null)
            _SettingRow(
              'Dados locais',
              Symbols.bank,
              () => open(
                'Dados locais',
                stack([const AppText(S.local), label(context, S.cloudError)]),
              ),
            )
          else
            _SettingRow(
              S.loginAccount,
              Symbols.user,
              () => openAccountOptions(context, account!),
            ),
        ]),
        const SizedBox(height: Gap.xl),
        _Group('Preferências', [
          _SettingRow(
            S.currentCurrency,
            Symbols.money,
            () => ChoiceField<String>(
              S.currentCurrency,
              store.box.get('currency') ?? currency,
              currencyOptions,
              changeCurrency,
              pills: false,
              searchHint: S.searchCurrencies,
            ).open(context),
            subtitle: store.box.get('currency') ?? currency,
          ),
          _SettingRow(
            S.biometricLock,
            Symbols.fingerprint,
            () => open(S.biometricLock, const _BiometricPage()),
          ),
        ]),
        const SizedBox(height: Gap.xl),
        _Group(S.records, [
          _SettingRow(
            S.bankAccount,
            Symbols.bank,
            () => openBankAccounts(context, store),
          ),
          _SettingRow(
            S.creditCards,
            Symbols.card,
            () => openCreditCards(
              context,
              store,
              store.box.get('currency') ?? currency,
            ),
          ),
        ]),
        const SizedBox(height: Gap.xl),
        _Group('Armazenamento', [
          _SettingRow(
            'Apagar dados',
            Symbols.remove,
            () => open(
              'Armazenamento',
              StorageSelection(store, carts, synced: sync != null),
            ),
          ),
        ]),
        const SizedBox(height: Gap.xl),
        _Group('Suporte', [
          _SettingRow(
            termsTitle,
            Symbols.receipt,
            () => openLegal(context, terms: true),
          ),
          _SettingRow(
            S.privacy,
            Symbols.receipt,
            () => openLegal(context, terms: false),
          ),
          _SettingRow(
            'Info',
            Symbols.info,
            () => open('Info', const InfoDocument()),
          ),
        ]),
        const SizedBox(height: Gap.l),
      ],
    );
  }
}

class _SettingRow {
  final String title;
  final Glyph icon;
  final VoidCallback onTap;
  final String? subtitle;
  final bool destructive;
  const _SettingRow(
    this.title,
    this.icon,
    this.onTap, {
    this.subtitle,
    this.destructive = false,
  });
}

class _Profile extends StatelessWidget {
  final Store store;
  final Sync sync;
  final Account account;
  const _Profile(this.store, this.sync, this.account);

  Future<void> logout(BuildContext context) async {
    final overlay = Overlay.of(context, rootOverlay: true);
    if (!await confirm(context, S.logoutQuestion)) return;
    try {
      await account.logout();
    } catch (_) {
      if (overlay.mounted) {
        showMessage(overlay, S.loginError, status: MessageStatus.error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = sync.user;
    final name = user.displayName ?? user.email ?? S.settings;
    return stack([
      Column(
        spacing: Gap.s,
        children: [
          CircleAvatar(
            radius: Dim.calculatorArt / 2,
            backgroundColor: context.surfaceAlt,
            foregroundColor: context.forest,
            foregroundImage: user.photoURL == null
                ? null
                : NetworkImage(user.photoURL!),
            child: Text(
              name.characters.first.toUpperCase(),
              style: Type.large.copyWith(color: context.forest),
            ),
          ),
          Text(
            name.toUpperCase(),
            style: Type.heading.copyWith(color: context.ink),
            textAlign: TextAlign.center,
          ),
          label(context, user.email ?? ''),
          Seal(S.sync[store.status.index], context.secondary),
        ],
      ),
      _Group('Conta', [
        _SettingRow(S.logout, Symbols.logout, () => logout(context)),
        _SettingRow(
          S.deleteAccount,
          Symbols.remove,
          () => deleteAccount(context, account, sync, store),
          destructive: true,
        ),
      ]),
    ]);
  }
}

void openAccountOptions(
  BuildContext context,
  Account account, {
  bool register = false,
}) {
  openSettingsChild(
    context,
    S.loginAccount,
    _AccountOptions(account, register: register),
  );
}

class _AccountOptions extends StatefulWidget {
  final Account account;
  final bool register;
  const _AccountOptions(this.account, {required this.register});

  @override
  State<_AccountOptions> createState() => _AccountOptionsState();
}

class _AccountOptionsState extends State<_AccountOptions> {
  bool busy = false;

  Future<void> login(bool apple) async {
    if (busy) return;
    setState(() => busy = true);
    final overlay = Overlay.of(context, rootOverlay: true);
    try {
      await widget.account.login(apple);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        debugPrint('[Auth] login:canceled provider=google');
        return;
      }
      debugPrint('[Auth] login:error provider=google code=${e.code.name}');
      if (overlay.mounted) {
        showMessage(overlay, authError(e), status: MessageStatus.error);
      }
    } on TimeoutException {
      debugPrint('[Auth] login:timeout provider=${apple ? 'apple' : 'google'}');
      if (overlay.mounted) {
        showMessage(overlay, S.loginTimeout, status: MessageStatus.error);
      }
    } on FirebaseAuthException catch (e) {
      debugPrint('[Auth] login:error provider=firebase code=${e.code}');
      if (overlay.mounted) {
        showMessage(overlay, authError(e), status: MessageStatus.error);
      }
    } on PlatformException catch (e) {
      debugPrint('[Auth] login:error provider=platform code=${e.code}');
      if (overlay.mounted) {
        showMessage(overlay, authError(e), status: MessageStatus.error);
      }
    } catch (e) {
      debugPrint('[Auth] login:error type=${e.runtimeType}');
      if (overlay.mounted) {
        showMessage(overlay, authError(e), status: MessageStatus.error);
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => stack([
    _Group('Escolha como continuar', [
      _SettingRow(
        S.loginEmail,
        Symbols.mail,
        busy
            ? () {}
            : () => openSettingsChild(
                context,
                widget.register ? S.createAccount : S.loginEmail,
                EmailForm(widget.account, register: widget.register),
              ),
      ),
      _SettingRow(
        S.loginGoogle,
        Symbols.google,
        busy ? () {} : () => login(false),
      ),
      if (const bool.fromEnvironment('APPLE_LOGIN') &&
          Theme.of(context).platform == TargetPlatform.iOS)
        _SettingRow(
          S.loginApple,
          Symbols.apple,
          busy ? () {} : () => login(true),
        ),
    ]),
    if (busy) const Center(child: LoadingIndicator()),
    label(context, S.authHint),
  ]);
}

class _BiometricPage extends StatefulWidget {
  const _BiometricPage();

  @override
  State<_BiometricPage> createState() => _BiometricPageState();
}

class _BiometricPageState extends State<_BiometricPage> {
  bool busy = false;

  Future<void> _toggle(bool next) async {
    if (busy) return;
    setState(() => busy = true);
    final overlay = Overlay.of(context, rootOverlay: true);
    try {
      final result = await BiometricLock.setEnabled(next);
      if (result == null && overlay.mounted) {
        showMessage(
          overlay,
          S.biometricUnavailable,
          status: MessageStatus.info,
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: BiometricLock.enabled,
    builder: (context, on, _) => stack([
      const AppText(S.biometricDescription),
      Material(
        color: context.surface,
        clipBehavior: Clip.antiAlias,
        borderRadius: Corners.card,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Dim.tap),
          child: Padding(
            padding: Pad.page,
            child: Row(
              children: [
                Expanded(child: Text(S.biometricLock, style: Type.lead)),
                Switch(value: on, onChanged: busy ? null : _toggle),
              ],
            ),
          ),
        ),
      ),
      label(context, S.biometricDetails),
    ]),
  );
}

class _Group extends StatelessWidget {
  final String title;
  final List<_SettingRow> items;
  const _Group(this.title, this.items);

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        header: true,
        child: Padding(
          padding: const EdgeInsets.only(bottom: Gap.xs),
          child: AppText(
            title,
            style: Type.small.copyWith(
              fontWeight: Weight.medium,
              color: context.secondary,
            ),
          ),
        ),
      ),
      for (final row in items)
        InkWell(
          enableFeedback: false,
          borderRadius: Corners.card,
          onTap: row.onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: Dim.tap),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Gap.xs,
                vertical: Gap.m,
              ),
              child: Row(
                spacing: Gap.m,
                children: [
                  IconCircle(
                    row.icon,
                    color: row.destructive ? context.error : context.ink,
                    background: context.base,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          row.title,
                          style: Type.body.copyWith(
                            fontWeight: Weight.medium,
                            color: row.destructive
                                ? context.error
                                : context.ink,
                          ),
                        ),
                        if (row.subtitle != null)
                          Text(
                            row.subtitle!,
                            style: Type.small.copyWith(
                              color: context.secondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Mark(Symbols.next, color: context.secondary),
                ],
              ),
            ),
          ),
        ),
    ],
  );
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
