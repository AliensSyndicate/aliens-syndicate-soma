import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:soma/app/biometric_lock.dart';
import 'package:soma/design/ui.dart';

void main() {
  late Directory dir;
  var prompts = 0;
  var allow = true;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('biometric');
    Hive.init(dir.path);
    prompts = 0;
    allow = true;
    BiometricLock.enabled.value = false;
    BiometricLock.startLocked.value = false;
    BiometricLock.checkAvailable = () async => true;
    BiometricLock.prompt = () async {
      prompts++;
      return allow;
    };
  });

  tearDown(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  testWidgets('pede a biometria na abertura quando ativada', (tester) async {
    await tester.runAsync(() => BiometricLock.setEnabled(true));
    BiometricLock.enabled.value = false;
    prompts = 0;
    allow = false;

    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: BiometricGate(child: Text('conteúdo')),
      ),
    );
    await tester.runAsync(BiometricLock.init);
    await tester.pumpAndSettle();

    expect(prompts, 1);
    expect(find.text('conteúdo'), findsNothing);
  });

  testWidgets('mantém a tela atual ao voltar do segundo plano', (tester) async {
    BiometricLock.enabled.value = true;
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: BiometricGate(child: MaterialApp(home: Text('início'))),
      ),
    );
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(MaterialPageRoute<void>(builder: (_) => const Text('detalhe')));
    await tester.pumpAndSettle();

    var exits = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.pop') exits++;
        return null;
      },
    );

    allow = false;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('detalhe'), findsNothing);
    await tester.binding.handlePopRoute();
    expect(exits, 1);

    allow = true;
    await tester.tap(find.text(S.biometricRetry));
    await tester.pumpAndSettle();
    expect(find.text('detalhe'), findsOneWidget);
  });

  test('desativar exige a biometria', () async {
    await BiometricLock.setEnabled(true);

    allow = false;
    expect(await BiometricLock.setEnabled(false), false);
    expect(BiometricLock.enabled.value, true);

    allow = true;
    expect(await BiometricLock.setEnabled(false), true);
    expect(BiometricLock.enabled.value, false);
    expect(prompts, 3);
  });
}
