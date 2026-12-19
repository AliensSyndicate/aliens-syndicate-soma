import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soma/design/molecules/controls.dart';
import 'package:soma/design/tokens/motion.dart';

void main() {
  testWidgets('faixa com desfazer some ao fim da duração', (tester) async {
    final key = GlobalKey<ScaffoldMessengerState>();
    await tester.pumpWidget(
      MaterialApp(
        scaffoldMessengerKey: key,
        home: const Scaffold(body: SizedBox()),
      ),
    );
    showMessage(key.currentState!, 'Lançamento excluído', undo: () {});
    await tester.pump();
    expect(find.text('Lançamento excluído'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    await tester.pump(Motion.undo + const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Lançamento excluído'), findsNothing);
  });
}
