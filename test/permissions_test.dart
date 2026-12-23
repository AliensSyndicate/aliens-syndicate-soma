import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:soma/app/permissions.dart';
import 'package:soma/design/ui.dart';
import 'package:soma/features/finance/data/store.dart';
import 'package:soma/features/finance/domain/dates.dart';
import 'package:soma/features/finance/domain/ledger.dart';
import 'package:soma/features/finance/presentation/editor.dart';
import 'package:soma/features/shopping/cart.dart';
import 'package:soma/features/shopping/details.dart';
import 'package:soma/features/shopping/label/scanned_product.dart';
import 'package:soma/features/shopping/receipt/receipt_model.dart';
import 'package:soma/features/shopping/scan_camera.dart';
import 'package:soma/features/shopping/scanner.dart';
import 'package:soma/main.dart';

class _FakeGateway implements PermissionGateway {
  final Map<AppPermission, PermissionStatus> current;
  final Map<AppPermission, PermissionStatus> next;
  final List<AppPermission> requested = [];
  int settingsOpened = 0;

  _FakeGateway({
    Map<AppPermission, PermissionStatus>? current,
    Map<AppPermission, PermissionStatus>? next,
  }) : current = current ?? {},
       next = next ?? {};

  @override
  Future<PermissionStatus> status(AppPermission permission) async =>
      current[permission] ?? PermissionStatus.denied;

  @override
  Future<PermissionStatus> request(AppPermission permission) async {
    requested.add(permission);
    final result = next[permission] ?? PermissionStatus.granted;
    current[permission] = result;
    return result;
  }

  @override
  Future<bool> openSettings() async {
    settingsOpened++;
    return true;
  }
}

class _FakeCamera implements ScanCamera {
  @override
  Future<void> start(ValueChanged<List<Barcode>> onCodes) async {}
  @override
  Future<void> stop() async {}
  @override
  Widget preview() => const SizedBox.expand();
  @override
  Future<void> setTorch(bool on) async {}
  @override
  Future<ScannedProduct> readLabel(Size window) async => const ScannedProduct();
  @override
  Future<ScannedProduct?> pickLabel() async => const ScannedProduct();
  @override
  Future<ReceiptScan> readReceipt() async => const ReceiptScan('vazia', []);
  @override
  Future<ReceiptScan?> pickReceipt() async => const ReceiptScan('vazia', []);
  @override
  Future<void> dispose() async {}
}

void main() {
  late Store store;
  late CartStore carts;
  late Cart cart;
  late _FakeGateway gateway;

  setUpAll(() => initializeDateFormatting('pt_BR'));

  setUp(() async {
    gateway = _FakeGateway();
    AppPermissions.gateway = gateway;
    ScanCamera.create = _FakeCamera.new;
    store = Store(await Hive.openBox<String>('perm_store', bytes: Uint8List(0)));
    carts = CartStore();
    cart = Cart('Mercado');
    await carts.save(cart);
  });

  tearDown(() async {
    AppPermissions.gateway = const DevicePermissions();
    ScanCamera.create = DeviceScanCamera.new;
    await Hive.close();
  });

  testWidgets('Permissão já concedida não abre modal sheet', (t) async {
    gateway.current[AppPermission.notifications] = PermissionStatus.granted;
    late bool allowed;
    await t.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () async => allowed = await AppPermissions.ensure(
                  context,
                  AppPermission.notifications,
                ),
                child: const Text('pedir'),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('pedir'));
    await t.pumpAndSettle();
    expect(allowed, isTrue);
    expect(find.text(S.permissionNotificationsTitle), findsNothing);
    expect(gateway.requested, isEmpty);
  });

  testWidgets('Sheet genérico só chama o sistema após toque em Permitir', (
    t,
  ) async {
    late bool allowed;
    await t.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () async => allowed = await AppPermissions.ensure(
                  context,
                  AppPermission.camera,
                ),
                child: const Text('pedir'),
              ),
            ),
          ),
        ),
      ),
    );

    // Recusa no sheet: não dispara prompt nativo.
    await t.tap(find.text('pedir'));
    await t.pumpAndSettle();
    expect(find.byTooltip(S.close), findsNothing);
    expect(find.text(S.permissionCameraTitle), findsOneWidget);
    expect(find.text(S.permissionCameraBody), findsOneWidget);
    await t.tap(find.text(S.notNow));
    await t.pumpAndSettle();
    expect(allowed, isFalse);
    expect(gateway.requested, isEmpty);

    // Confirma no sheet: dispara prompt nativo e concede.
    await t.tap(find.text('pedir'));
    await t.pumpAndSettle();
    await t.tap(find.text(S.allow));
    await t.pumpAndSettle();
    expect(allowed, isTrue);
    expect(gateway.requested, [AppPermission.camera]);
  });

  testWidgets('Permissão bloqueada oferece abrir configurações', (t) async {
    gateway.current[AppPermission.notifications] =
        PermissionStatus.permanentlyDenied;
    late bool allowed;
    await t.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () async => allowed = await AppPermissions.ensure(
                  context,
                  AppPermission.notifications,
                ),
                child: const Text('pedir'),
              ),
            ),
          ),
        ),
      ),
    );

    await t.tap(find.text('pedir'));
    await t.pumpAndSettle();
    expect(find.text(S.permissionNotificationsBlocked), findsOneWidget);
    expect(find.text(S.openSettings), findsOneWidget);
    await t.tap(find.text(S.openSettings));
    await t.pumpAndSettle();
    expect(allowed, isFalse);
    expect(gateway.settingsOpened, 1);
    expect(gateway.requested, isEmpty);
  });

  testWidgets('Editor só pede notificação ao ativar um lembrete', (t) async {
    await t.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: Editor(store, Bill('Aluguel', 1000, day(DateTime.now()))),
      ),
    );
    await t.pumpAndSettle();
    expect(gateway.requested, isEmpty);

    // Abre o seletor de lembrete e escolhe "No dia".
    final reminderField = find.text(S.reminder);
    await t.drag(find.byType(Scrollable).first, const Offset(0, -400));
    await t.pumpAndSettle();
    await t.tap(reminderField);
    await t.pumpAndSettle();
    await t.tap(find.text(S.sameDay));
    await t.pumpAndSettle();
    await t.tap(find.text(S.confirm));
    await t.pumpAndSettle();

    // Abre o modal sheet de permissão de notificações.
    expect(find.text(S.permissionNotificationsTitle), findsOneWidget);
    await t.tap(find.text(S.notNow));
    await t.pumpAndSettle();
    expect(gateway.requested, isEmpty);
    expect(find.text(S.noReminder), findsOneWidget);

    // Tenta novamente e permite.
    await t.tap(find.text(S.reminder));
    await t.pumpAndSettle();
    await t.tap(find.text(S.sameDay));
    await t.pumpAndSettle();
    await t.tap(find.text(S.confirm));
    await t.pumpAndSettle();
    await t.tap(find.text(S.allow));
    await t.pumpAndSettle();

    expect(gateway.requested, [AppPermission.notifications]);
    expect(find.text(S.noReminder), findsNothing);
  });

  testWidgets('Carrinho só pede câmera ao abrir um modo de leitura', (t) async {
    final view = t.view;
    view.devicePixelRatio = 1;
    view.physicalSize = const Size(400, 850);
    addTearDown(view.reset);

    await t.pumpWidget(
      SomaApp(
        home: CartDetails(carts, store, cart.id, 'BRL'),
      ),
    );
    await t.pumpAndSettle();
    expect(gateway.requested, isEmpty);
    expect(find.byType(CartScanner), findsNothing);

    // Toca em escanear e recusa no sheet: câmera não monta.
    await t.tap(find.text(S.cartScan.toUpperCase()));
    await t.pumpAndSettle();
    expect(find.text(S.permissionCameraTitle), findsOneWidget);
    await t.tap(find.text(S.notNow));
    await t.pumpAndSettle();
    expect(find.byType(CartScanner), findsNothing);
    expect(gateway.requested, isEmpty);

    // Toca novamente e permite: câmera monta.
    await t.tap(find.text(S.cartScan.toUpperCase()));
    await t.pumpAndSettle();
    await t.tap(find.text(S.allow));
    await t.pumpAndSettle();
    expect(gateway.requested, [AppPermission.camera]);
    expect(find.byType(CartScanner), findsOneWidget);
  });
}
