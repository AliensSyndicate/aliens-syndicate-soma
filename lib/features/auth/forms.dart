import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../design/ui.dart';
import '../finance/data/store.dart';
import 'account.dart';
import '../settings/legal.dart';

String authError(Object error) =>
    switch (error is FirebaseAuthException ? error.code : '') {
      'invalid-credential' ||
      'wrong-password' ||
      'user-not-found' => S.wrongCredential,
      'email-already-in-use' => S.emailInUse,
      'weak-password' => S.weakPassword,
      'too-many-requests' => 'Muitas tentativas. Aguarde e tente novamente.',
      'network-request-failed' => 'Confira sua conexão e tente novamente.',
      'invalid-email' => S.invalidEmail,
      _ => S.loginError,
    };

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

class DeleteAccountForm extends StatefulWidget {
  final Account account;
  final Sync sync;
  final Store store;
  const DeleteAccountForm(this.account, this.sync, this.store, {super.key});
  @override
  State<DeleteAccountForm> createState() => _DeleteAccountFormState();
}

class _DeleteAccountFormState extends State<DeleteAccountForm> {
  final password = TextEditingController();
  bool busy = false;

  @override
  void dispose() {
    password.dispose();
    super.dispose();
  }

  bool get usesPassword =>
      widget.sync.user.providerData.any((p) => p.providerId == 'password');

  Future<void> delete() async {
    final overlay = Overlay.of(context, rootOverlay: true);
    final navigator = Navigator.of(context);
    setState(() => busy = true);
    try {
      await widget.account.delete(
        widget.sync,
        widget.store,
        password: password.text,
      );
      if (mounted) navigator.pop();
      if (overlay.mounted) {
        showMessage(overlay, S.accountDeleted, status: MessageStatus.success);
      }
    } catch (e) {
      if (overlay.mounted) {
        showMessage(overlay, authError(e), status: MessageStatus.error);
      }
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => stack([
    const AppText(S.deleteAccountWarning),
    if (usesPassword) field(S.password, password, obscure: true, maxLines: 1),
    textAction(
      onPressed: busy ? null : delete,
      title: S.deleteAccount,
      destructive: true,
    ),
  ]);
}
