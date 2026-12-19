import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'app/shell.dart';
import 'design/ui.dart';
import 'features/auth/account.dart';
import 'features/auth/firebase_boot.dart';
import 'features/finance/data/store.dart';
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
  runApp(Root(reminders, cloud));
}

class Root extends StatefulWidget {
  final Reminders reminders;
  final bool cloud;
  const Root(this.reminders, this.cloud, {super.key});
  @override
  State<Root> createState() => _RootState();
}

class _RootState extends State<Root> {
  StreamSubscription<User?>? sub;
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
      store = null;
      failed = false;
    });
    try {
      final key = user == null
          ? 'local'
          : 'uid_${sha256.convert(utf8.encode(user.uid))}';
      final box = await Hive.openBox<String>(key);
      if (v != version || !mounted) return;
      final local = Store(box, reminders: widget.reminders);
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
      sync: sync,
      account: widget.cloud ? Account() : null,
    );
  }
}

class Soma extends StatefulWidget {
  final Store store;
  final Account? account;
  final Sync? sync;
  const Soma(this.store, {super.key, this.account, this.sync});
  @override
  State<Soma> createState() => _SomaState();
}

class _SomaState extends State<Soma> {
  late ThemeMode theme = ThemeMode.values.byName(
    widget.store.box.get('theme') ?? 'system',
  );
  @override
  Widget build(BuildContext context) => SomaApp(
    themeMode: theme,
    home: Shell(widget.store, widget.account, widget.sync, theme, (v) {
      widget.store.box.put('theme', v.name);
      setState(() => theme = v);
    }),
  );
}

class SomaApp extends StatelessWidget {
  final ThemeMode themeMode;
  final Widget home;
  const SomaApp({
    super.key,
    required this.home,
    this.themeMode = ThemeMode.system,
  });

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: S.title,
    debugShowCheckedModeBanner: false,
    theme: appTheme(false),
    darkTheme: appTheme(true),
    themeMode: themeMode,
    locale: const Locale('pt', 'BR'),
    supportedLocales: const [Locale('pt', 'BR')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    builder: (context, child) => SystemBars(child: child!),
    home: home,
  );
}
