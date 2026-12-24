import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../design/ui.dart';
import '../finance/data/store.dart';
import 'account.dart';
import '../settings/legal.dart';

String authError(Object error) {
  if (error is TimeoutException) return S.loginTimeout;
  if (error is GoogleSignInException) return S.loginError;
  if (error is PlatformException) {
    if (error.code.toLowerCase().contains('network')) {
      return 'Confira sua conexão e tente novamente.';
    }
    return S.loginError;
  }
  return switch (error is FirebaseAuthException ? error.code : '') {
    'invalid-credential' ||
    'wrong-password' ||
    'user-not-found' => S.wrongCredential,
    'email-already-in-use' => S.emailInUse,
    'account-exists-with-different-credential' =>
      S.accountExistsDifferentMethod,
    'user-disabled' => S.accountDisabled,
    'weak-password' => S.weakPassword,
    'requires-recent-login' => S.recentLoginRequired,
    'too-many-requests' => 'Muitas tentativas. Aguarde e tente novamente.',
    'network-request-failed' => 'Confira sua conexão e tente novamente.',
    'invalid-email' => S.invalidEmail,
    _ => S.loginError,
  };
}

String deleteError(Object error) {
  if (error is FirebaseException) {
    return switch (error.code) {
      'invalid-credential' ||
      'wrong-password' ||
      'user-not-found' => S.wrongCredential,
      'requires-recent-login' => S.recentLoginRequired,
      'too-many-requests' => 'Muitas tentativas. Aguarde e tente novamente.',
      'network-request-failed' ||
      'unavailable' => 'Confira sua conexão e tente novamente.',
      _ => S.deleteAccountError,
    };
  }
  return S.deleteAccountError;
}

class EmailForm extends StatefulWidget {
  final Account account;
  final bool register;
  const EmailForm(this.account, {super.key, this.register = false});
  @override
  State<EmailForm> createState() => _EmailFormState();
}

class _EmailFormState extends State<EmailForm> {
  static final _address = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  String? notice;
  var form = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirmation = TextEditingController();
  bool accepted = false, hidden = true, confirmHidden = true;
  Map<String, bool> get rules => {
    '8 caracteres ou mais': password.text.length >= 8,
    'Letra maiúscula': RegExp('[A-Z]').hasMatch(password.text),
    'Letra minúscula': RegExp('[a-z]').hasMatch(password.text),
    'Número': RegExp('[0-9]').hasMatch(password.text),
  };
  late bool creating = widget.register;
  bool busy = false;

  @override
  void dispose() {
    confirmation.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy || !form.currentState!.validate()) return;
    if (creating && !accepted) {
      setState(
        () => notice = 'Aceite os termos de uso e a política de privacidade.',
      );
      return;
    }
    setState(() {
      busy = true;
      notice = null;
    });
    try {
      await widget.account.emailLogin(
        email.text.trim(),
        password.text,
        create: creating,
      );
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.maybePop(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          notice = authError(e);
        });
      }
    }
  }

  Future<void> forgot() async {
    final address = email.text.trim();
    if (!_address.hasMatch(address)) {
      setState(() => notice = S.invalidEmail);
      return;
    }
    setState(() {
      busy = true;
      notice = null;
    });
    String result = S.resetSent;
    try {
      await widget.account.resetPassword(address);
    } catch (e) {
      if (e is! FirebaseAuthException || e.code != 'user-not-found') {
        result = authError(e);
      }
    }
    if (mounted) {
      setState(() {
        busy = false;
        notice = result;
      });
    }
  }

  Widget secret({required bool confirm}) {
    final obscure = confirm ? confirmHidden : hidden;
    return TextFormField(
      controller: confirm ? confirmation : password,
      enabled: !busy,
      obscureText: obscure,
      autocorrect: false,
      enableSuggestions: false,
      keyboardType: TextInputType.visiblePassword,
      onChanged: creating && !confirm ? (_) => setState(() {}) : null,
      decoration: InputDecoration(
        labelText: confirm ? 'Confirmar senha' : S.password,
        suffixIcon: action(
          obscure ? 'Mostrar senha' : 'Ocultar senha',
          obscure ? Symbols.showPassword : Symbols.hidePassword,
          () => setState(() {
            if (confirm) {
              confirmHidden = !confirmHidden;
            } else {
              hidden = !hidden;
            }
          }),
        ),
      ),
      validator: (raw) {
        final value = raw ?? '';
        if (value.isEmpty) return S.required;
        if (confirm) {
          return value == password.text ? null : 'As senhas não coincidem.';
        }
        if (creating) {
          return rules.containsValue(false)
              ? 'Confira os requisitos da senha.'
              : null;
        }
        return value.length < 6 ? 'Use pelo menos 6 caracteres.' : null;
      },
    );
  }

  @override
  Widget build(BuildContext context) => Form(
    key: form,
    child: stack([
      field(
        S.email,
        email,
        required: true,
        enabled: !busy,
        maxLines: 1,
        keyboard: TextInputType.emailAddress,
        validate: (v) => _address.hasMatch(v) ? null : S.invalidEmail,
      ),
      secret(confirm: false),
      if (creating) ...[
        Wrap(
          spacing: Gap.m,
          runSpacing: Gap.xs,
          children: [
            for (final rule in rules.entries)
              AppText(
                '${rule.value ? "✓" : "○"} ${rule.key}',
                muted: !rule.value,
              ),
          ],
        ),
        secret(confirm: true),
        CheckboxListTile(
          contentPadding: Pad.none,
          controlAffinity: ListTileControlAffinity.leading,
          value: accepted,
          onChanged: busy ? null : (v) => setState(() => accepted = v ?? false),
          title: const Text(
            'Li e aceito os termos de uso e a política de privacidade.',
          ),
        ),
        Wrap(
          children: [
            textAction(
              onPressed: busy ? null : () => openLegal(context, terms: true),
              title: termsTitle,
            ),
            textAction(
              onPressed: busy ? null : () => openLegal(context, terms: false),
              title: S.privacy,
            ),
          ],
        ),
      ],
      if (notice case final text?)
        Semantics(liveRegion: true, child: AppText(text)),
      primary(creating ? S.createAccount : S.signIn, busy ? null : submit),
      textAction(
        onPressed: busy
            ? null
            : () => setState(() {
                notice = null;
                creating = !creating;
                password.clear();
                confirmation.clear();
                accepted = false;
                hidden = confirmHidden = true;
                form = GlobalKey<FormState>();
              }),
        title: creating ? S.haveAccount : S.createAccount,
      ),
      if (!creating)
        textAction(onPressed: busy ? null : forgot, title: S.forgotPassword),
    ]),
  );
}

/// Confirma no diálogo padrão e apaga a conta. Conta com senha a pede ali.
Future<void> deleteAccount(
  BuildContext context,
  Account account,
  Sync sync,
  Store store,
) async {
  final overlay = Overlay.of(context, rootOverlay: true);
  final localNavigator = Navigator.of(context);
  final menu = MenuScope.of(context);
  var password = '';
  final usesPassword = Account.needsPassword(sync.user);
  final confirmed = await confirm(
    context,
    S.deleteAccountQuestion,
    content: stack([
      const AppText(S.deleteAccountWarning),
      if (usesPassword) _PasswordField((value) => password = value),
    ]),
  );
  if (!confirmed || !context.mounted) return;
  final navigator = Navigator.of(context, rootNavigator: true);
  var loading = true;
  unawaited(
    showGeneralDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: false,
      barrierColor: InkTone.scrim,
      pageBuilder: (_, _, _) => const PopScope(
        canPop: false,
        child: Center(child: LoadingIndicator()),
      ),
    ).whenComplete(() => loading = false),
  );
  try {
    await account.delete(sync, store, password: password);
    if (loading && navigator.mounted) navigator.pop();
    if (localNavigator.mounted) {
      localNavigator.popUntil((route) => route.isFirst);
      menu?.onSelect(0);
    }
    if (overlay.mounted) {
      showMessage(overlay, S.accountDeleted, status: MessageStatus.success);
    }
  } catch (e) {
    if (loading && navigator.mounted) navigator.pop();
    if (overlay.mounted) {
      showMessage(overlay, deleteError(e), status: MessageStatus.error);
    }
  }
}

class _PasswordField extends StatefulWidget {
  final ValueChanged<String> onChanged;
  const _PasswordField(this.onChanged);
  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  final password = TextEditingController();

  @override
  void dispose() {
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => field(
    S.password,
    password,
    obscure: true,
    maxLines: 1,
    onChanged: widget.onChanged,
  );
}
