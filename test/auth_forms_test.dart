import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soma/design/ui.dart';
import 'package:soma/features/auth/account.dart';
import 'package:soma/features/auth/forms.dart';
import 'package:soma/main.dart';

class FakeAccount extends Account {
  final calls = <(String, bool)>[];
  @override
  Future<void> emailLogin(
    String email,
    String password, {
    required bool create,
  }) async => calls.add((email, create));
}

void main() {
  testWidgets('Login por e-mail valida os campos e cria conta', (t) async {
    final account = FakeAccount();
    await t.pumpWidget(SomaApp(home: Scaffold(body: EmailForm(account))));
    await t.tap(find.text(S.signIn));
    await t.pumpAndSettle();
    expect(account.calls, isEmpty);

    await t.tap(find.text(S.createAccount));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField).first, 'a@b.com');
    await t.enterText(find.byType(TextFormField).last, 'curta');
    await t.tap(find.text(S.createAccount));
    await t.pumpAndSettle();
    expect(account.calls, isEmpty);

    await t.enterText(find.byType(TextFormField).last, 'senha-longa');
    await t.tap(find.text(S.createAccount));
    await t.pumpAndSettle();
    expect(account.calls, [('a@b.com', true)]);
  });
}
