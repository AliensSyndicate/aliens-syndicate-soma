import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../design/ui.dart';
import 'forms.dart';

class VerifyEmail extends StatefulWidget {
  final User user;
  final ValueChanged<User> verified;
  const VerifyEmail(this.user, this.verified, {super.key});
  @override
  State<VerifyEmail> createState() => _VerifyEmailState();
}

class _VerifyEmailState extends State<VerifyEmail> {
  late final Timer timer;
  bool busy = false;
  int cooldown = 0;
  String message = '';
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (cooldown > 0) setState(() => cooldown--);
      if (t.tick % 4 == 0) run(silent: true);
    });
    run(send: true);
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  Future<void> run({bool send = false, bool silent = false}) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      if (send) {
        await widget.user.sendEmailVerification();
        if (!mounted) return;
        cooldown = 60;
        message =
            'Enviamos um link de confirmação. Confira também a pasta de spam.';
      } else {
        await widget.user.reload();
        final current = FirebaseAuth.instance.currentUser;
        if (!mounted || current == null || current.uid != widget.user.uid) {
          return;
        }
        if (current.emailVerified) {
          await current.getIdToken(true);
          if (mounted &&
              FirebaseAuth.instance.currentUser?.uid == current.uid) {
            timer.cancel();
            widget.verified(current);
          }
        } else if (!silent) {
          message = 'O e-mail ainda não foi confirmado.';
        }
      }
    } catch (e) {
      if (!silent) message = authError(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListView(
        padding: Pad.page,
        children: [
          stack([
            heading('Confirme seu e-mail'),
            AppText(widget.user.email ?? ''),
            AppText(message),
            primary('Já confirmei', busy ? null : () => run()),
            textAction(
              title: cooldown > 0
                  ? 'Reenviar em ${cooldown}s'
                  : 'Reenviar e-mail',
              onPressed: busy || cooldown > 0 ? null : () => run(send: true),
            ),
            textAction(
              title: S.logout,
              onPressed: () => FirebaseAuth.instance.signOut(),
            ),
          ]),
        ],
      ),
    ),
  );
}
