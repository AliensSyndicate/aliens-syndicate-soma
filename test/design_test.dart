import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soma/design/ui.dart';

void main() {
  testWidgets('Botões executam a ação sem feedback de toque', (tester) async {
    var taps = 0;
    void tap() {
      taps++;
    }

    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: Scaffold(
          body: Column(
            children: [
              primary('Salvar', tap),
              textAction(title: 'Editar', onPressed: tap),
              outlineAction(title: 'Entrar', onPressed: tap),
              action('Adicionar', Symbols.add, tap),
              picker(['Dia', 'Mês'], 0, (_) => tap()),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final buttons = tester.widgetList<InkWell>(find.byType(InkWell)).toList();
    expect(buttons, hasLength(6));
    for (final button in buttons) {
      expect(button.enableFeedback, isFalse);
      expect(
        button.overlayColor?.resolve({WidgetState.pressed}),
        InkTone.transparent,
      );
    }
    for (final title in ['Salvar', 'Editar', 'Entrar', 'Dia', 'Mês']) {
      await tester.tap(find.text(title));
    }
    await tester.tap(find.byTooltip('Adicionar'));
    expect(taps, 6);
  });

  test('Telas usam tokens e componentes do design system', () {
    final inline = RegExp(
      r'\b(?:Icons|HugeIcons|Colors|EdgeInsets|BorderRadius)\.|'
      r'\b(?:TextStyle|Color|Icon|HugeIcon|TextButton|IconButton|FilledButton|OutlinedButton)\(|'
      r'\b(?:spacing|fontSize|radius|height|width|iconSize):\s*\d',
    );
    final violations = <String>[];
    for (final file in Directory(
      'lib',
    ).listSync(recursive: true).whereType<File>()) {
      final path = file.uri.path;
      if (!path.endsWith('.dart') || path.startsWith('lib/design/')) continue;
      for (final (index, line) in file.readAsLinesSync().indexed) {
        if (inline.hasMatch(line)) {
          violations.add('$path:${index + 1} ${line.trim()}');
        }
      }
    }
    expect(violations, isEmpty);
  });

  testWidgets(
    'Seção expansível usa o ícone compartilhado e revela o conteúdo',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ExpandableSection(
              title: 'Opções',
              initiallyExpanded: false,
              children: const [AppText('Detalhes')],
            ),
          ),
        ),
      );
      expect(tester.widget<Mark>(find.byType(Mark)).glyph, Symbols.down);
      expect(find.text('Detalhes'), findsNothing);
      await tester.tap(find.text('Opções'));
      await tester.pumpAndSettle();
      expect(find.text('Detalhes'), findsOneWidget);
    },
  );
}
