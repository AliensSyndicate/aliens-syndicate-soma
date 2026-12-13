import 'package:bruci/shared/widgets/feedback_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('center toast is plain text with no underline, centred', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (BuildContext context) => TextButton(
            onPressed: () =>
                showCenterToast(context, 'Sharing is on', positive: true),
            child: const Text('go'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    final Finder toast = find.text('Sharing is on');
    expect(toast, findsOneWidget);
    // Resolved style: the overlay has no Material of its own, so without one
    // the text would be drawn with the yellow double underline.
    final TextStyle resolved = DefaultTextStyle.of(
      tester.element(toast),
    ).style.merge(tester.widget<Text>(toast).style);
    expect(resolved.decoration, TextDecoration.none);
    expect(
      find.ancestor(of: toast, matching: find.byType(Material)),
      findsWidgets,
    );

    final Size screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    final Offset center = tester.getCenter(toast);
    expect(center.dx, closeTo(screen.width / 2, 1));
    expect(center.dy, closeTo(screen.height / 2, 1));

    await tester.pump(const Duration(seconds: 5));
  });
}
