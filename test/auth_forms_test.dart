import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:soma/design/ui.dart';
import 'package:soma/features/auth/account.dart';
import 'package:soma/features/auth/forms.dart';
import 'package:soma/features/finance/data/store.dart';
import 'package:soma/features/settings/settings.dart';
import 'package:soma/main.dart';

class FakeUserInfo implements UserInfo {
  @override
  final String providerId;
  FakeUserInfo(this.providerId);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeUser implements User {
  @override
  final String uid;
  @override
  final List<UserInfo> providerData;
  FakeUser(this.uid, List<String> providers)
    : providerData = [for (final p in providers) FakeUserInfo(p)];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeSync implements Sync {
  @override
  final User user;
  FakeSync(this.user);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeStore implements Store {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeAccount extends Account {
  String? reset;
  String? deletedPassword;
  Object? deleteFailure;
  Completer<void>? deleteGate;
  Object? loginFailure;
  Completer<void>? loginGate;
  int loginCalls = 0;

  @override
  Future<void> login(bool apple) async {
    loginCalls++;
    if (loginGate != null) await loginGate!.future;
    if (loginFailure != null) throw loginFailure!;
  }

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

  @override
  Future<void> delete(Sync sync, Store store, {String password = ''}) async {
    deletedPassword = password;
    if (deleteGate != null) await deleteGate!.future;
    if (deleteFailure != null) throw deleteFailure!;
  }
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

  test('Account.needsPassword e deleteError cobrem provedores e falhas', () {
    expect(Account.needsPassword(FakeUser('u1', ['password'])), isTrue);
    expect(Account.needsPassword(FakeUser('u2', ['google.com'])), isFalse);
    expect(Account.needsPassword(FakeUser('u3', ['apple.com'])), isFalse);
    expect(
      Account.needsPassword(FakeUser('u4', ['google.com', 'password'])),
      isFalse,
    );
    expect(
      deleteError(FirebaseAuthException(code: 'wrong-password')),
      S.wrongCredential,
    );
    expect(
      deleteError(FirebaseAuthException(code: 'requires-recent-login')),
      S.recentLoginRequired,
    );
    expect(
      deleteError(FirebaseException(plugin: 'cloud_firestore', code: 'unavailable')),
      'Confira sua conexão e tente novamente.',
    );
    expect(deleteError(StateError('falha')), S.deleteAccountError);
  });

  testWidgets('Exclusão pede senha só quando necessário e bloqueia durante operação', (
    t,
  ) async {
    final account = FakeAccount()..deleteGate = Completer<void>();
    final sync = FakeSync(FakeUser('u1', ['password']));
    final store = FakeStore();
    int? selectedTab;
    await t.pumpWidget(
      MenuScope(
        menu: () => TabBarMenu(
          onCalendar: (_) {},
          onCalculation: (_) {},
          onFilter: (_) {},
          onSelect: (i) => selectedTab = i,
          newEntry: () {},
          newCart: () {},
          openSettings: () {},
          tab: 5,
        ),
        child: SomaApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => primary(
                S.deleteAccount,
                () => deleteAccount(context, account, sync, store),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text(S.deleteAccount));
    await t.pumpAndSettle();
    expect(find.byType(TextFormField), findsOneWidget);
    await t.enterText(find.byType(TextFormField), 'Senha123');
    await t.tap(find.text(S.confirm));
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    expect(find.byType(LoadingIndicator), findsOneWidget);
    account.deleteGate!.complete();
    await t.pumpAndSettle();
    expect(account.deletedPassword, 'Senha123');
    expect(selectedTab, 0);
    expect(find.byType(LoadingIndicator), findsNothing);
    expect(find.text(S.accountDeleted), findsOneWidget);
  });

  testWidgets('Exclusão com Google não pede senha e exibe erro adequado', (
    t,
  ) async {
    final account = FakeAccount()
      ..deleteFailure = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
      );
    final sync = FakeSync(FakeUser('u2', ['google.com']));
    final store = FakeStore();
    await t.pumpWidget(
      SomaApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => primary(
              S.deleteAccount,
              () => deleteAccount(context, account, sync, store),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text(S.deleteAccount));
    await t.pumpAndSettle();
    expect(find.byType(TextFormField), findsNothing);
    await t.tap(find.text(S.confirm));
    await t.pumpAndSettle();
    expect(find.text(S.deleteAccountError), findsOneWidget);
  });

  testWidgets('Login com Google ignora cancelamento, evita duplo toque e permite nova tentativa', (
    t,
  ) async {
    final account = FakeAccount()
      ..loginGate = Completer<void>()
      ..loginFailure = const GoogleSignInException(
        code: GoogleSignInExceptionCode.canceled,
      );
    await t.pumpWidget(
      SomaApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => primary(
              S.loginAccount,
              () => openAccountOptions(context, account),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text(S.loginAccount));
    await t.pumpAndSettle();
    await t.tap(find.text(S.loginGoogle));
    await t.pump();
    expect(find.byType(LoadingIndicator), findsOneWidget);
    await t.tap(find.text(S.loginGoogle));
    account.loginGate!.complete();
    await t.pumpAndSettle();
    expect(account.loginCalls, 1);
    expect(find.byType(LoadingIndicator), findsNothing);
    expect(find.text(S.loginError), findsNothing);

    // Nova tentativa imediata após cancelamento.
    account
      ..loginGate = null
      ..loginFailure = null;
    await t.tap(find.text(S.loginGoogle));
    await t.pumpAndSettle();
    expect(account.loginCalls, 2);
    expect(find.byType(LoadingIndicator), findsNothing);
  });

  testWidgets('Login com Google encerra carregamento em timeout e exibe mensagem clara', (
    t,
  ) async {
    final account = FakeAccount()..loginFailure = TimeoutException('timeout');
    await t.pumpWidget(
      SomaApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => primary(
              S.loginAccount,
              () => openAccountOptions(context, account),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text(S.loginAccount));
    await t.pumpAndSettle();
    await t.tap(find.text(S.loginGoogle));
    await t.pumpAndSettle();
    expect(find.byType(LoadingIndicator), findsNothing);
    expect(find.text(S.loginTimeout), findsOneWidget);
  });

  testWidgets('Login com Google exibe erro específico de rede do Firebase', (
    t,
  ) async {
    final account = FakeAccount()
      ..loginFailure = FirebaseAuthException(code: 'network-request-failed');
    await t.pumpWidget(
      SomaApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => primary(
              S.loginAccount,
              () => openAccountOptions(context, account),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text(S.loginAccount));
    await t.pumpAndSettle();
    await t.tap(find.text(S.loginGoogle));
    await t.pumpAndSettle();
    expect(find.byType(LoadingIndicator), findsNothing);
    expect(find.text('Confira sua conexão e tente novamente.'), findsOneWidget);
  });

  test('authError mapeia timeout, conta desativada e provedor diferente', () {
    expect(authError(TimeoutException('timeout')), S.loginTimeout);
    expect(
      authError(FirebaseAuthException(code: 'user-disabled')),
      S.accountDisabled,
    );
    expect(
      authError(
        FirebaseAuthException(code: 'account-exists-with-different-credential'),
      ),
      S.accountExistsDifferentMethod,
    );
  });
}
