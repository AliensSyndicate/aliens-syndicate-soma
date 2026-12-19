import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soma/design/ui.dart';

Widget host(List<String> names) => MaterialApp(
  home: Scaffold(
    body: SingleChildScrollView(
      child: AnimatedItems([
        for (final n in names)
          AnimatedItem(n, SizedBox(height: 50, child: Text(n))),
      ]),
    ),
  ),
);

void main() {
  testWidgets('item removido encolhe e os demais sobem', (t) async {
    await t.pumpWidget(host(['a', 'b', 'c']));
    final before = t.getTopLeft(find.text('c')).dy;
    await t.pumpWidget(host(['a', 'c']));
    await t.pump(const Duration(milliseconds: 150));
    expect(find.text('b'), findsOneWidget);
    expect(t.getTopLeft(find.text('c')).dy, lessThan(before));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('b'), findsNothing);
  });

  testWidgets('item novo abre espaço com animação', (t) async {
    await t.pumpWidget(host(['a', 'c']));
    await t.pumpWidget(host(['a', 'b', 'c']));
    await t.pump(const Duration(milliseconds: 100));
    expect(find.text('b'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 400));
    expect(t.getSize(find.text('b')).height, greaterThan(0));
  });
}
