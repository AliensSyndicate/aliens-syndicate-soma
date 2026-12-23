import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soma/design/ui.dart';

void main() {
  testWidgets('Confirmação abre como sheet, com X e título à esquerda', (
    t,
  ) async {
    late bool result;
    await t.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () async =>
                    result = await confirm(context, 'Excluir?'),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('abrir'));
    await t.pumpAndSettle();
    expect(find.byTooltip(S.close), findsOneWidget);
    expect(find.text('Excluir?'), findsOneWidget);
    expect(find.text(S.cancel), findsOneWidget);
    expect(find.text(S.confirm), findsOneWidget);
    await t.tap(find.text(S.confirm));
    await t.pumpAndSettle();
    expect(result, isTrue);
  });
}
