import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soma/design/ui.dart';

Future<void> open(
  WidgetTester tester, {
  bool headerDragOnly = false,
  required Widget child,
  EdgeInsets padding = EdgeInsets.zero,
  bool settle = true,
}) async {
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(padding: padding),
      child: MaterialApp(
        theme: appTheme(),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => sheet<void>(
                  context,
                  title: 'Título',
                  headerDragOnly: headerDragOnly,
                  child: child,
                ),
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Abrir'));
  if (settle) await tester.pumpAndSettle();
}

void main() {
  for (final headerDragOnly in [false, true]) {
    final mode = headerDragOnly ? 'só cabeçalho' : 'livre';
    testWidgets('Transição linear e fechamento pelo X em $mode', (
      tester,
    ) async {
      await open(
        tester,
        headerDragOnly: headerDragOnly,
        child: const Text('Corpo'),
        settle: false,
      );
      await tester.pump();
      final panel = find.byKey(const ValueKey('sheet'));
      final bottom =
          tester.view.physicalSize.height / tester.view.devicePixelRatio;
      // O cartão flutua: a margem de baixo desliza junto.
      final height = tester.getSize(panel).height + Gap.s;
      final step = Motion.sheet ~/ 4;
      void check(double fraction) {
        expect(
          tester.getTopLeft(panel).dy,
          closeTo(bottom - height * fraction, 0.1),
        );
      }

      check(0);
      for (var i = 1; i <= 4; i++) {
        await tester.pump(step);
        check(i / 4);
      }
      final close = find.byTooltip(S.close);
      expect(
        tester.getCenter(close).dx,
        lessThan(tester.getTopLeft(find.text('Título')).dx),
      );
      await tester.tap(close);
      await tester.pump();
      for (var i = 3; i > 0; i--) {
        await tester.pump(step);
        check(i / 4);
      }
      await tester.pumpAndSettle();
      expect(panel, findsNothing);
    });

    testWidgets('Arrastar na margem vazia do cabeçalho fecha $mode', (
      tester,
    ) async {
      await open(
        tester,
        headerDragOnly: headerDragOnly,
        child: const Text('Corpo'),
      );
      final panel = find.byKey(const ValueKey('sheet'));
      final start = tester.getTopRight(panel) + const Offset(-Gap.wide, 6);
      await tester.dragFrom(start, const Offset(0, 160));
      await tester.pumpAndSettle();
      expect(panel, findsNothing);
    });
  }

  testWidgets(
    'Conteúdo curto fecha ao arrastar sobre um botão sem executar a ação',
    (tester) async {
      var pressed = false;
      await open(tester, child: primary('Salvar', () => pressed = true));
      await tester.drag(find.text('Salvar'), const Offset(0, 160));
      await tester.pumpAndSettle();
      expect(pressed, isFalse);
      expect(find.text('Salvar'), findsNothing);
    },
  );

  testWidgets(
    'Conteúdo longo mantém o cabeçalho fixo e permite rolar o corpo',
    (tester) async {
      await open(
        tester,
        child: const SizedBox(height: 1200, child: Text('Corpo')),
      );
      final header = tester.getTopLeft(find.text('Título'));
      final body = tester.getTopLeft(find.text('Corpo'));
      await tester.dragFrom(const Offset(400, 400), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('Título')), header);
      expect(tester.getTopLeft(find.text('Corpo')).dy, lessThan(body.dy));
    },
  );

  testWidgets('Overlay usa preto com 60% de opacidade', (tester) async {
    await open(tester, child: const Text('Conteúdo'));
    final barriers = tester
        .widgetList<ModalBarrier>(find.byType(ModalBarrier))
        .map((b) => b.color);
    expect(barriers, contains(const Color(0x99000000)));
  });

  testWidgets('Toque no overlay fecha o sheet', (tester) async {
    await open(tester, child: const Text('Conteúdo'));
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
    expect(find.text('Conteúdo'), findsNothing);
  });

  testWidgets('Conteúdo curto fecha ao arrastar para baixo em qualquer lugar', (
    tester,
  ) async {
    await open(tester, child: const Text('Conteúdo'));
    await tester.drag(find.text('Conteúdo'), const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(find.text('Conteúdo'), findsNothing);
  });

  testWidgets('Conteúdo curto volta à posição quando o arraste é curto', (
    tester,
  ) async {
    await open(tester, child: const Text('Conteúdo'));
    await tester.drag(find.text('Conteúdo'), const Offset(0, 30));
    await tester.pumpAndSettle();
    expect(find.text('Conteúdo'), findsOneWidget);
  });

  testWidgets('Conteúdo longo ignora arraste no corpo', (tester) async {
    await open(
      tester,
      child: const SizedBox(height: 1200, child: Text('Corpo')),
    );
    await tester.dragFrom(const Offset(400, 200), const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(find.text('Corpo'), findsOneWidget);
  });

  testWidgets('Conteúdo longo fecha ao arrastar para baixo pelo header', (
    tester,
  ) async {
    await open(
      tester,
      child: const SizedBox(height: 1200, child: Text('Corpo')),
    );
    await tester.drag(find.text('Título'), const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(find.text('Corpo'), findsNothing);
  });

  testWidgets('Conteúdo longo começa abaixo da barra de status', (
    tester,
  ) async {
    await open(
      tester,
      padding: const EdgeInsets.only(top: 40),
      child: const SizedBox(height: 1200, child: Text('Corpo')),
    );
    final top = tester.getTopLeft(find.byKey(const ValueKey('sheet'))).dy;
    expect(top, 40);
  });

  testWidgets('Conteúdo curto ocupa só a altura do conteúdo', (tester) async {
    await open(tester, child: const Text('Conteúdo'));
    final size = tester.getSize(find.byKey(const ValueKey('sheet')));
    expect(size.height, lessThan(300));
    expect(
      tester.getBottomLeft(find.byKey(const ValueKey('sheet'))).dy,
      moreOrLessEquals(600 - Gap.s, epsilon: 0.5),
    );
  });
}
