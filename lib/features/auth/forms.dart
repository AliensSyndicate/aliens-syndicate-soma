import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../design/ui.dart';
import '../finance/data/store.dart';
import 'account.dart';

String authError(Object error) =>
    switch (error is FirebaseAuthException ? error.code : '') {
      'invalid-credential' ||
      'wrong-password' ||
      'user-not-found' => S.wrongCredential,
      'email-already-in-use' => S.emailInUse,
      'weak-password' => S.weakPassword,
      _ => S.loginError,
    };

class EmailForm extends StatefulWidget {
  final Account account;
  const EmailForm(this.account, {super.key});
  @override
  State<EmailForm> createState() => _EmailFormState();
}

class _EmailFormState extends State<EmailForm> {
  static final _address = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  final form = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();
  bool creating = false, busy = false;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => busy = true);
    try {
      await widget.account.emailLogin(
        email.text.trim(),
        password.text,
        create: creating,
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (messenger.mounted) showMessage(messenger, authError(e));
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> forgot() async {
    final messenger = ScaffoldMessenger.of(context);
    final address = email.text.trim();
    if (!_address.hasMatch(address)) {
      showMessage(messenger, S.invalidEmail);
      return;
    }
    try {
      await widget.account.resetPassword(address);
      if (messenger.mounted) showMessage(messenger, S.resetSent);
    } catch (e) {
      if (messenger.mounted) showMessage(messenger, authError(e));
    }
  }

  @override
  Widget build(BuildContext context) => Form(
    key: form,
    child: stack([
      field(
        S.email,
        email,
        required: true,
        keyboard: TextInputType.emailAddress,
        validate: (v) => _address.hasMatch(v) ? null : S.invalidEmail,
      ),
      field(
        S.password,
        password,
        required: true,
        obscure: true,
        maxLines: 1,
        validate: (v) => creating && v.length < 8 ? S.weakPassword : null,
      ),
      primary(creating ? S.createAccount : S.signIn, busy ? null : submit),
      textAction(
        onPressed: () => setState(() => creating = !creating),
        title: creating ? S.haveAccount : S.createAccount,
      ),
      if (!creating) textAction(onPressed: forgot, title: S.forgotPassword),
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
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => busy = true);
    try {
      await widget.account.delete(
        widget.sync,
        widget.store,
        password: password.text,
      );
      if (mounted) navigator.pop();
      if (messenger.mounted) showMessage(messenger, S.accountDeleted);
    } catch (e) {
      if (messenger.mounted) showMessage(messenger, authError(e));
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
