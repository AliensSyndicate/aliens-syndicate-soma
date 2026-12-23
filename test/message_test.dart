import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soma/design/ui.dart';

void main() {
  Future<OverlayState> open(WidgetTester t) async {
    await t.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: const Scaffold(body: SizedBox()),
      ),
    );
    return t.state<OverlayState>(find.byType(Overlay).first);
  }

  Color? fill(WidgetTester t, String text) => t
      .widget<Material>(
        find
            .ancestor(of: find.text(text), matching: find.byType(Material))
            .first,
      )
      .color;

  testWidgets('desce no topo, na cor do status, e sobe sozinho', (t) async {
    final overlay = await open(t);
    showMessage(overlay, 'Salvo', status: MessageStatus.success);
    await t.pumpAndSettle();
    expect(find.text(S.messageSuccess), findsOneWidget);
    expect(t.getTopLeft(find.text('Salvo')).dy, lessThan(120));
    expect(fill(t, 'Salvo'), InkTone.green);
    expect(find.byType(IconButton), findsNothing);
    await t.pump(Motion.message);
    await t.pumpAndSettle();
    expect(find.text('Salvo'), findsNothing);
  });

  testWidgets('um aviso novo substitui o anterior', (t) async {
    final overlay = await open(t);
    showMessage(overlay, 'Primeiro', status: MessageStatus.info);
    await t.pumpAndSettle();
    expect(fill(t, 'Primeiro'), InkTone.blue);
    showMessage(overlay, 'Segundo', status: MessageStatus.error);
    await t.pumpAndSettle();
    expect(find.text('Primeiro'), findsNothing);
    expect(fill(t, 'Segundo'), InkTone.red);
  });

  testWidgets('com desfazer dura mais e executa a ação', (t) async {
    final overlay = await open(t);
    var undone = 0;
    showMessage(
      overlay,
      'Lançamento excluído',
      status: MessageStatus.success,
      undo: () => undone++,
    );
    await t.pumpAndSettle();
    await t.pump(Motion.message);
    await t.pumpAndSettle();
    expect(find.text('Lançamento excluído'), findsOneWidget);
    await t.tap(find.text(S.undo));
    await t.pumpAndSettle();
    expect(undone, 1);
    expect(find.text('Lançamento excluído'), findsNothing);
  });
}
