import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:soma/app/permissions.dart';
import 'package:soma/design/ui.dart';
import 'package:soma/features/calculators/calculations.dart';
import 'package:soma/features/calculators/copy.dart';
import 'package:soma/features/calculators/page.dart';
import 'package:soma/features/calculators/unit_comparison.dart';
import 'package:soma/features/finance/data/store.dart';
import 'package:soma/features/finance/domain/dates.dart';
import 'package:soma/features/finance/domain/ledger.dart';
import 'package:soma/features/finance/presentation/editor.dart';
import 'package:soma/features/home/home.dart';
import 'package:soma/features/shopping/cart.dart';

class _Gateway implements PermissionGateway {
  PermissionStatus current = PermissionStatus.denied;
  @override
  Future<PermissionStatus> status(AppPermission permission) async => current;
  @override
  Future<PermissionStatus> request(AppPermission permission) async =>
      current = PermissionStatus.granted;
  @override
  Future<bool> openSettings() async => true;
}

void main() {
  final today = day(DateTime.now());
  setUpAll(() => initializeDateFormatting('pt_BR'));
  tearDown(() async => Hive.close());

  test('lançamento sem valor começa em aberto, conclui e reabre', () {
    final book = Ledger()..create(Bill('Lembrete', 0, today));
    Occurrence item() => book.series.single.at(0)!;
    expect(item().done, isFalse);
    expect(book.settle(item().id, today), isTrue);
    expect(item().done, isTrue);
    book.reopen(item());
    expect(item().done, isFalse);
  });

  test('home lista receitas e despesas', () {
    final book = Ledger()
      ..create(Bill('Salário', 100, today, income: true))
      ..create(Bill('Luz', 100, today));
    expect(closestBills(book, today, false), hasLength(2));
  });

  test('comparativo escolhe o menor preço por unidade', () {
    expect(
      cheapest([(price: 500, quantity: 500), (price: 900, quantity: 1000)]),
      [1],
    );
    expect(
      cheapest([(price: 100, quantity: 1000), (price: 200, quantity: 2000)]),
      [0, 1],
    );
  });

  testWidgets('tela do comparativo aponta o item mais barato', (t) async {
    await t.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: const Scaffold(
          body: SingleChildScrollView(child: UnitComparison(currency: 'BRL')),
        ),
      ),
    );
    Future<void> enter(int index, String text) async {
      await t.enterText(find.byType(TextFormField).at(index), text);
      await t.pump();
    }

    await enter(0, '500');
    await enter(1, '500');
    await enter(2, '1000');
    await enter(3, '900');
    expect(find.text(Copy.cheapestItem(2)), findsOneWidget);
    await t.tap(find.text(Copy.addItem));
    await t.pumpAndSettle();
    expect(find.byType(TextFormField), findsNWidgets(6));
    await t.ensureVisible(find.byTooltip(Copy.removeItem).last);
    await t.tap(find.byTooltip(Copy.removeItem).last);
    await t.pumpAndSettle();
    expect(find.byType(TextFormField), findsNWidgets(4));
    await t.ensureVisible(find.text(Copy.clear));
    await t.tap(find.text(Copy.clear));
    await t.pumpAndSettle();
    expect(find.text(Copy.comparePrompt), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  for (final scale in [.8, 1.0, 1.3]) {
    testWidgets('cifrão alinhado e botão na altura do campo ($scale)', (
      t,
    ) async {
      await t.pumpWidget(
        MaterialApp(
          theme: appTheme(),
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: Scaffold(
              body: Column(
                children: [
                  field(
                    'Valor',
                    TextEditingController(text: '10,00'),
                    currency: 'BRL',
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: KeypadField(
                          label: 'Preço',
                          value: '1,00',
                          prefix: 'US\$',
                          active: false,
                          onTap: () {},
                        ),
                      ),
                      sendAction(S.addItem, null),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      expect(
        t.getCenter(find.text('R\$')).dy,
        moreOrLessEquals(t.getCenter(find.byType(EditableText)).dy, epsilon: 1),
      );
      expect(
        t.getSize(find.byTooltip(S.addItem)).height,
        moreOrLessEquals(
          t.getSize(find.byType(InputDecorator).last).height,
          epsilon: 1,
        ),
      );
    });
  }

  testWidgets('ícone desabilitado do cabeçalho usa a cor de borda', (t) async {
    await t.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: Scaffold(
          body: Builder(
            builder: (context) => Theme(
              data: cartTheme(context),
              child: toned(InkTone.text, [
                action('Enviar', Symbols.wallet, null),
              ]),
            ),
          ),
        ),
      ),
    );
    expect(IconTheme.of(t.element(find.byType(Mark))).color, InkTone.border);
  });

  Future<Store> open(String name) async =>
      Store(await Hive.openBox<String>(name, bytes: Uint8List(0)));

  testWidgets('formulário conclui no cadastro e desconclui na edição', (
    t,
  ) async {
    final store = await open('form');
    Future<void> submit(Editor editor, String button, String save) async {
      await t.pumpWidget(
        MaterialApp(key: UniqueKey(), theme: appTheme(), home: editor),
      );
      await t.pumpAndSettle();
      await t.ensureVisible(find.text(button));
      await t.pumpAndSettle();
      await t.tap(find.text(button));
      await t.pumpAndSettle();
      await t.tap(find.text(save));
      await t.pumpAndSettle();
    }

    await submit(
      Editor(store, Bill('Luz', 1000, today), frequency: Frequency.once),
      S.createDone,
      S.save,
    );
    var item = store.book.series.single.at(0)!;
    expect(item.done, isTrue);

    await submit(
      Editor(store, item.bill, item: item, frequency: Frequency.once),
      S.done,
      S.edit,
    );
    item = store.book.series.single.at(0)!;
    expect(item.done, isFalse);

    await submit(
      Editor(store, item.bill, item: item, frequency: Frequency.once),
      S.conclude,
      S.edit,
    );
    expect(store.book.series.single.at(0)!.done, isTrue);
  });

  testWidgets('concluir pelo formulário não pergunta o alcance', (t) async {
    final store = await open('recurring');
    await store.write(
      (b) => b.create(Bill('Luz', 1000, today), frequency: Frequency.monthly),
    );
    final item = store.book.series.single.at(0)!;
    await t.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: Editor(
          store,
          item.bill,
          item: item,
          frequency: Frequency.monthly,
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.ensureVisible(find.text(S.conclude));
    await t.pumpAndSettle();
    await t.tap(find.text(S.conclude));
    await t.pumpAndSettle();
    await t.tap(find.text(S.edit));
    await t.pumpAndSettle();
    expect(find.text(S.changeScope), findsNothing);
    final series = store.book.series.single;
    expect(series.at(0)!.done, isTrue);
    expect(series.at(1)!.done, isFalse);
  });

  for (final mode in [0, 3]) {
    testWidgets('calculadora $mode inclui no carrinho escolhido', (t) async {
      final carts = CartStore();
      await carts.save(Cart('Feira'));
      final box = await open('calc$mode');
      final cartAction = ValueNotifier<VoidCallback?>(null);
      await t.pumpWidget(
        MaterialApp(
          theme: appTheme(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  CalculatorCartButton(cartAction),
                  Calculators(
                    box: box.box,
                    carts: carts,
                    cartAction: cartAction,
                    currency: 'BRL',
                    mode: mode,
                    onMode: (_) {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      final values = mode == 0
          ? ['100', '10', '900']
          : ['1', '500', '2', '800'];
      expect(find.byTooltip(Copy.addToCart), findsNothing);
      for (final (i, value) in values.indexed) {
        await t.enterText(find.byType(TextFormField).at(i), value);
        await t.pumpAndSettle();
      }
      await t.ensureVisible(find.byTooltip(Copy.addToCart));
      await t.tap(find.byTooltip(Copy.addToCart));
      await t.pumpAndSettle();
      await t.tap(find.text('Feira'));
      await t.pumpAndSettle();
      final line = carts.carts.single.items.single;
      expect(line.subtotal, mode == 0 ? 900 : 800);
      expect(line.quantity, mode == 0 ? '10' : '1');
      await t.pump(Motion.message);
      await t.pumpAndSettle();
    });
  }

  testWidgets('sheet de lembrete pede a permissão antes das opções', (t) async {
    final previous = AppPermissions.gateway;
    AppPermissions.gateway = _Gateway();
    addTearDown(() => AppPermissions.gateway = previous);
    await t.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                reminderSheet(context, -1, const TimeOfDay(hour: 7, minute: 0)),
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await t.tap(find.text('abrir'));
    await t.pumpAndSettle();
    expect(find.text(S.permissionNotificationsBody), findsOneWidget);
    expect(find.text(S.sameDay), findsNothing);
    await t.tap(find.text(S.allow));
    await t.pumpAndSettle();
    expect(find.text(S.sameDay), findsOneWidget);
    expect(find.text(S.permissionNotificationsBody), findsNothing);
  });
}
