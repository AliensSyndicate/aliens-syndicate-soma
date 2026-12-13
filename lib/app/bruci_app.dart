import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../core/design/app_theme.dart';
import '../core/design/tokens.dart';
import '../shared/widgets/system_bars.dart';
import '../core/l10n/l10n.dart';
import '../core/l10n/locale_resolver.dart';
import '../core/navigation/app_router.dart';
import 'app_root.dart';
import 'app_scope.dart';
import 'app_services.dart';

/// The application widget: theme, translations, navigation and services.
class BruciApp extends StatelessWidget {
  const BruciApp({
    super.key,
    required this.services,
    this.repaintKey,
    this.navigatorKey,
  });

  final AppServices services;

  /// Wraps the whole app so the screenshot option can capture it.
  final GlobalKey? repaintKey;
  final GlobalKey<NavigatorState>? navigatorKey;

  @override
  Widget build(BuildContext context) => AppScope(
    services: services,
    child: RepaintBoundary(
      key: repaintKey,
      child: MaterialApp(
        navigatorKey: navigatorKey,
        debugShowCheckedModeBanner: false,
        // Default system bars: the main screen colour. Screens that use another
        // colour override them (see AppRouter and SosScreen).
        builder: (BuildContext context, Widget? child) => SystemBars(
          color: BackgroundColors.screen,
          child: child ?? const SizedBox.shrink(),
        ),
        onGenerateTitle: (BuildContext context) => context.l10n.appName,
        theme: AppTheme.dark(),
        localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocales.supported,
        localeListResolutionCallback: (
          List<Locale>? locales,
          Iterable<Locale> _,
        ) => AppLocales.resolve(locales),
        onGenerateRoute: AppRouter.onGenerateRoute,
        home: const AppRoot(),
      ),
    ),
  );
}
