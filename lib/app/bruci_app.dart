import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../core/design/app_theme.dart';
import '../core/l10n/l10n.dart';
import '../core/l10n/locale_resolver.dart';
import '../core/navigation/app_router.dart';
import 'app_root.dart';
import 'app_scope.dart';
import 'app_services.dart';

/// The application widget: theme, translations, navigation and services.
class BruciApp extends StatelessWidget {
  const BruciApp({super.key, required this.services, this.repaintKey, this.navigatorKey});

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
            onGenerateTitle: (BuildContext context) => context.l10n.appName,
            theme: AppTheme.light(),
            localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocales.supported,
            localeListResolutionCallback: (List<Locale>? locales, Iterable<Locale> _) =>
                AppLocales.resolve(locales),
            onGenerateRoute: AppRouter.onGenerateRoute,
            home: const AppRoot(),
          ),
        ),
      );
}
