import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soma/design/ui.dart';
import 'package:soma/features/auth/account.dart';
import 'package:soma/features/auth/forms.dart';
import 'package:soma/main.dart';

class FakeAccount extends Account {
  String? reset;
  @override
  Future<void> resetPassword(String email) async {
    reset = email;
  }

  final calls = <(String, bool)>[];
  @override
  Future<void> emailLogin(
    String email,
    String password, {
    required bool create,
  }) async => calls.add((email, create));
}

void main() {
  testWidgets('Recuperação valida o e-mail e login aceita senha antiga', (
    t,
  ) async {
    final account = FakeAccount();
    await t.pumpWidget(SomaApp(home: Scaffold(body: EmailForm(account))));
    await t.tap(find.text(S.forgotPassword));
    await t.pumpAndSettle();
    expect(account.reset, isNull);
    await t.enterText(find.byType(TextFormField).first, ' a@b.com ');
    await t.tap(find.text(S.forgotPassword));
    await t.pumpAndSettle();
    expect(account.reset, 'a@b.com');
    await t.enterText(find.byType(TextFormField).last, 'antiga');
    await t.tap(find.text(S.signIn));
    await t.pumpAndSettle();
    expect(account.calls, [('a@b.com', false)]);
  });
  testWidgets('Cadastro exige senha forte, confirmação e aceite', (t) async {
    final account = FakeAccount();
    await t.pumpWidget(
      SomaApp(
        home: Scaffold(body: SingleChildScrollView(child: EmailForm(account))),
      ),
    );
    Future<void> submit() async {
      final button = find.text(S.createAccount);
      await t.ensureVisible(button);
      await t.tap(button);
      await t.pumpAndSettle();
    }

    await submit();
    final fields = find.byType(TextFormField);
    await t.enterText(fields.first, 'a@b.com');
    await t.enterText(fields.at(1), 'senha-longa');
    await t.enterText(fields.last, 'senha-longa');
    await submit();
    expect(account.calls, isEmpty);
    await t.enterText(fields.at(1), 'Senha123');
    await submit();
    expect(find.text('As senhas não coincidem.'), findsOneWidget);
    await t.enterText(fields.last, 'Senha123');
    await submit();
    expect(account.calls, isEmpty);
    await t.ensureVisible(find.byType(Checkbox));
    await t.tap(find.byType(Checkbox));
    await t.pumpAndSettle();
    await submit();
    expect(account.calls, [('a@b.com', true)]);
  });
}
