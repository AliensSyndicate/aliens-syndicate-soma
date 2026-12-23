import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'app/shell.dart';
import 'app/splash.dart';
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
  // Mantém a marca do sistema até o primeiro quadro já ter o SVG pronto.
  PictureInfo? logo;
  try {
    logo = await loadWordmark();
  } catch (error) {
    debugPrint('Falha ao carregar a marca: $error');
  }
  // Antes do primeiro quadro: trocar depois faz as barras do Android piscarem.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(Root(logo));
}

class Root extends StatefulWidget {
  final PictureInfo? logo;
  const Root(this.logo, {super.key});
  @override
  State<Root> createState() => _RootState();
}

class _RootState extends State<Root> {
  final reminders = Reminders();
  bool cloud = false, initialized = false, showingSplash = true;
  late CartStore localCarts;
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
    initialize();
  }

  Future<void> initialize() async {
    try {
      await Hive.initFlutter();
      try {
        await reminders.init();
      } catch (_) {}
      try {
        await bootFirebase();
        cloud = true;
      } catch (_) {
        cloud = false;
      }
      localCarts = CartStore(await Hive.openBox<String>('carts'));
      if (!mounted) return;
      if (cloud) {
        sub = FirebaseAuth.instance.authStateChanges().listen(open);
      } else {
        await open(null);
      }
      initialized = true;
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  void retry() {
    if (initialized) {
      open(cloud ? FirebaseAuth.instance.currentUser : null);
    } else {
      setState(() => failed = false);
      initialize();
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
          ? localCarts
          : CartStore(await Hive.openBox<String>('carts_$key'), key);
      unawaited(rememberActiveBox(key));
      if (v != version || !mounted) return;
      activeCarts = carts;
      final local = Store(box, reminders: reminders);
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
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        fit: StackFit.expand,
        children: [
          destination(),
          if (showingSplash)
            Splash(
              logo: widget.logo,
              onFinished: () => setState(() => showingSplash = false),
            ),
        ],
      ),
    );
  }

  Widget destination() {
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
                      primary(S.retry, retry),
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
      account: cloud ? Account() : null,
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
