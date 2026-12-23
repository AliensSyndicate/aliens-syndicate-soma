import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'app/shell.dart';
import 'design/ui.dart';
import 'features/auth/account.dart';
import 'features/auth/verify_email.dart';
import 'features/auth/firebase_boot.dart';
import 'features/finance/data/store.dart';
import 'features/statement/resumo_mock.dart';
import 'features/shopping/cart.dart';
import 'features/notifications/background_settle.dart';
import 'features/notifications/reminders.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await Hive.initFlutter();
  final reminders = Reminders();
  try {
    await reminders.init();
  } catch (_) {}
  bool cloud = true;
  try {
    await bootFirebase();
  } catch (_) {
    cloud = false;
  }
  // Box próprio e fora da conta: carrinhos nunca vão para o Firebase.
  final carts = CartStore(await Hive.openBox<String>('carts'));
  runApp(Root(reminders, cloud, carts));
}

class Root extends StatefulWidget {
  final Reminders reminders;
  final bool cloud;
  final CartStore carts;
  const Root(this.reminders, this.cloud, this.carts, {super.key});
  @override
  State<Root> createState() => _RootState();
}

class _RootState extends State<Root> {
  StreamSubscription<User?>? sub;
  late CartStore activeCarts;
  User? pending;
  Store? store;
  Sync? sync;
  bool failed = false;
  int version = 0;
  @override
  void initState() {
    super.initState();
    if (widget.cloud) {
      sub = FirebaseAuth.instance.authStateChanges().listen(open);
    } else {
      open(null);
    }
  }

  Future<void> open(User? user) async {
    final v = ++version;
    sync?.close();
    sync = null;
    setState(() {
      pending =
          user != null &&
              !user.emailVerified &&
              user.providerData.any((p) => p.providerId == 'password')
          ? user
          : null;
      store = null;
      failed = false;
    });
    if (pending != null) return;
    try {
      final key = user == null
          ? 'local'
          : 'uid_${sha256.convert(utf8.encode(user.uid))}';
      final box = await Hive.openBox<String>(key);
      final carts = user == null
          ? widget.carts
          : CartStore(await Hive.openBox<String>('carts_$key'), key);
      unawaited(rememberActiveBox(key));
      if (v != version || !mounted) return;
      activeCarts = carts;
      final local = Store(box, reminders: widget.reminders);
      previewCalendar = kDebugMode;
      if (user != null) sync = Sync(user, local)..start();
      setState(() => store = local);
      unawaited(local.schedule());
    } catch (_) {
      if (mounted && v == version) setState(() => failed = true);
    }
  }

  @override
  void dispose() {
    sync?.close();
    sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (pending case final user?) {
      return SomaApp(home: VerifyEmail(user, open, key: ValueKey(user.uid)));
    }
    final local = store;
    if (local == null) {
      return SomaApp(
        home: Scaffold(
          body: Center(
            child: failed
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const AppText(S.loadError),
                      primary(
                        S.retry,
                        () => open(
                          widget.cloud
                              ? FirebaseAuth.instance.currentUser
                              : null,
                        ),
                      ),
                    ],
                  )
                : const LoadingIndicator(),
          ),
        ),
      );
    }
    return Soma(
      local,
      key: ValueKey(version),
      carts: activeCarts,
      sync: sync,
      account: widget.cloud ? Account() : null,
    );
  }
}

class Soma extends StatefulWidget {
  final Store store;
  final Account? account;
  final Sync? sync;
  final CartStore? carts;
  const Soma(this.store, {super.key, this.account, this.sync, this.carts});
  @override
  State<Soma> createState() => _SomaState();
}

class _SomaState extends State<Soma> {
  final shell = GlobalKey<ShellState>();

  @override
  Widget build(BuildContext context) => MenuScope(
    menu: () => shell.currentState?.menu(),
    child: SomaApp(
      home: Shell(
        widget.store,
        widget.account,
        widget.sync,
        key: shell,
        carts: widget.carts,
      ),
    ),
  );
}

class SomaApp extends StatelessWidget {
  final Widget home;
  const SomaApp({super.key, required this.home});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: S.title,
    debugShowCheckedModeBanner: false,
    theme: appTheme(),
    locale: const Locale('pt', 'BR'),
    supportedLocales: const [Locale('pt', 'BR')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    builder: (context, child) => SystemBars(child: child!),
    home: home,
  );
}
