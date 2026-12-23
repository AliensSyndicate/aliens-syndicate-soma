import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soma/app/splash.dart';

void main() {
  testWidgets('Abertura mostra o logo e sai quando já está pronta', (t) async {
    final logo = await t.runAsync(loadWordmark);
    expect(logo, isNotNull);
    var finished = 0;
    await t.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Splash(logo: logo, onFinished: () => finished++),
      ),
    );
    // O primeiro é o fundo azul; o último, o logo.
    double fade(Finder f) => t.widget<FadeTransition>(f).opacity.value;
    expect(fade(find.byType(FadeTransition).first), 1);
    expect(fade(find.byType(FadeTransition).last), 1);
    await t.pumpAndSettle();
    expect(fade(find.byType(FadeTransition).first), 0);
    expect(finished, 1);
  });

  testWidgets('Abertura segura o fundo azul até a Home ficar pronta', (
    t,
  ) async {
    final logo = await t.runAsync(loadWordmark);
    var finished = 0;
    Widget build(bool ready) => Directionality(
      textDirection: TextDirection.ltr,
      child: Splash(logo: logo, ready: ready, onFinished: () => finished++),
    );
    double fade(Finder f) => t.widget<FadeTransition>(f).opacity.value;

    await t.pumpWidget(build(false));
    await t.pump(const Duration(seconds: 1));
    expect(fade(find.byType(FadeTransition).first), 1);
    expect(fade(find.byType(FadeTransition).last), 1);
    expect(finished, 0);

    await t.pumpWidget(build(true));
    await t.pumpAndSettle();
    expect(fade(find.byType(FadeTransition).first), 0);
    expect(finished, 1);
  });
}
