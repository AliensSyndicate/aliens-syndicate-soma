import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'app/biometric_lock.dart';
import 'app/shell.dart';
import 'app/splash.dart';
import 'design/ui.dart';
import 'features/auth/account.dart';
import 'features/auth/verify_email.dart';
import 'features/auth/firebase_boot.dart';
import 'features/finance/data/store.dart';
import 'features/shopping/cart.dart';
import 'features/notifications/background_settle.dart';
import 'features/notifications/reminders.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Sem await antes de runApp: o primeiro quadro sobe imediatamente.
  final hiveReady = Hive.initFlutter();
  final firebaseReady = initFirebase()
      .then((_) => true)
      .catchError((Object _) => false);
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  unawaited(
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]),
  );
  runApp(Root(hiveReady: hiveReady, firebaseReady: firebaseReady));
}

class Root extends StatefulWidget {
  final Future<void>? hiveReady;
  final Future<bool>? firebaseReady;
  const Root({super.key, this.hiveReady, this.firebaseReady});
  @override
  State<Root> createState() => _RootState();
}

class _RootState extends State<Root> {
  final reminders = Reminders();
  bool cloud = false, initialized = false, showingSplash = true;
  StreamSubscription<User?>? sub;
  late CartStore activeCarts;
  Future<void>? _appCheck;
  (String?, bool)? _session;
  User? pending;
  Store? store;
  Sync? sync;
  bool failed = false;
  int version = 0;

  bool get _ready => store != null || pending != null || failed;

  bool _needsVerification(User? user) =>
      user != null &&
      !user.emailVerified &&
      user.providerData.any((p) => p.providerId == 'password');

  bool _sameSession(User? user) =>
      _session == (user?.uid, _needsVerification(user));

  @override
  void initState() {
    super.initState();
    initialize();
  }

  Future<void> initialize() async {
    unawaited(reminders.init().catchError((Object _) {}));
    try {
      await (widget.hiveReady ?? Hive.initFlutter());
      await BiometricLock.init();
      cloud =
          await (widget.firebaseReady ??
              initFirebase().then((_) => true).catchError((Object _) => false));
      if (!mounted) return;
      if (cloud) {
        _appCheck = activateAppCheck()
            .timeout(const Duration(seconds: 10))
            .then((_) => debugPrint('[Auth] app_check:activated'))
            .catchError((Object e) {
              debugPrint('[Auth] app_check:skipped type=${e.runtimeType}');
            });
        if (hasTestCredentials) {
          await _appCheck;
          await signInTestUser();
        }
        if (!mounted) return;
        await open(FirebaseAuth.instance.currentUser);
        if (!mounted) return;
        sub = FirebaseAuth.instance.authStateChanges().listen((user) {
          if (!_sameSession(user)) open(user);
        });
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
    final needsVerify = _needsVerification(user);
    _session = (user?.uid, needsVerify);
    debugPrint(
      '[Auth] session:open authenticated=${user != null} '
      'needsVerify=$needsVerify',
    );
    sync?.close();
    sync = null;
    if (needsVerify) {
      setState(() {
        pending = user;
        store = null;
        failed = false;
      });
      debugPrint('[Auth] session:verify_email');
      return;
    }
    if (pending != null || store != null || failed) {
      setState(() {
        pending = null;
        store = null;
        failed = false;
      });
    }
    try {
      final key = user == null
          ? 'local'
          : 'uid_${sha256.convert(utf8.encode(user.uid))}';
      final cartsBoxName = user == null ? 'carts' : 'carts_$key';
      debugPrint('[Auth] session:load_boxes:start');
      final boxes = await Future.wait([
        Hive.openBox<String>(key),
        Hive.openBox<String>(cartsBoxName),
      ]).timeout(const Duration(seconds: 15));
      debugPrint('[Auth] session:load_boxes:ok');
      unawaited(rememberActiveBox(key));
      if (v != version || !mounted) return;
      activeCarts = CartStore(boxes[1], user == null ? 'local' : key);
      final local = Store(boxes[0], reminders: reminders);
      if (user != null) {
        if (await Hive.boxExists('local')) {
          final localBox = await Hive.openBox<String>('local');
          try {
            await importLocalLedger(local, localBox);
          } finally {
            if (localBox.isOpen) await localBox.close();
          }
          if (v != version || !mounted) return;
        }
        final nextSync = Sync(user, local);
        sync = nextSync;
        unawaited(
          (_appCheck ?? Future.value()).then((_) {
            if (mounted && v == version && !nextSync.closed) {
              debugPrint('[Auth] session:sync:start');
              nextSync.start();
            }
          }),
        );
      }
      setState(() => store = local);
      debugPrint('[Auth] session:ready authenticated=${user != null}');
      unawaited(local.schedule());
    } catch (e) {
      debugPrint('[Auth] session:open:error type=${e.runtimeType}');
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
          BiometricGate(child: destination()),
          if (showingSplash)
            Splash(
              ready: _ready,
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
      if (showingSplash && !failed) return const SizedBox.shrink();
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
