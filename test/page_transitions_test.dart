import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soma/design/ui.dart';

void main() {
  testWidgets('Rotas usam fade-in no appTheme em todas as plataformas', (
    t,
  ) async {
    final theme = appTheme();
    for (final platform in TargetPlatform.values) {
      expect(
        theme.pageTransitionsTheme.builders[platform],
        isA<FadePageTransitionsBuilder>(),
      );
    }

    await t.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Builder(
          builder: (context) => Scaffold(
            body: primary(
              'Abrir',
              () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const Scaffold(body: Text('Destino')),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await t.tap(find.text('Abrir'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));

    final fade = t.widget<FadeTransition>(
      find
          .ancestor(
            of: find.text('Destino'),
            matching: find.byType(FadeTransition),
          )
          .first,
    );
    expect(fade.opacity.value, greaterThan(0));
    expect(fade.opacity.value, lessThan(1));

    await t.pumpAndSettle();
    expect(fade.opacity.value, 1);
  });

  testWidgets('TabMotion usa fade-in na troca de telas do menu', (t) async {
    final controller = AnimationController(
      vsync: const TestVSync(),
      duration: Motion.slide,
      value: 0.5,
    );
    addTearDown(controller.dispose);

    await t.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: TabMotion(
          animation: controller,
          direction: 1,
          child: Builder(
            builder: (context) => TabMotion.enter(context, const Text('Tela')),
          ),
        ),
      ),
    );

    expect(
      find.ancestor(
        of: find.text('Tela'),
        matching: find.byType(SlideTransition),
      ),
      findsNothing,
    );
    final fade = t.widget<FadeTransition>(
      find
          .ancestor(
            of: find.text('Tela'),
            matching: find.byType(FadeTransition),
          )
          .first,
    );
    expect(fade.opacity.value, greaterThan(0));
    expect(fade.opacity.value, lessThan(1));
  });

  testWidgets('SwipePages mantém slide lateral entre tabs internas', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SwipePages(
            index: 0,
            count: 3,
            topInset: 0,
            onChanged: (_) {},
            builder: (_, i) => Text('Tab $i'),
          ),
        ),
      ),
    );

    expect(find.byType(PageView), findsOneWidget);
  });
}
