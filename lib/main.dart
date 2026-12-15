import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'app/app_services.dart';
import 'app/bruci_app.dart';
import 'bootstrap/launch_options.dart';
import 'bootstrap/production_bootstrap.dart';
import 'bootstrap/screenshot.dart';
import 'bootstrap/self_test.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(
    SystemChrome.setPreferredOrientations(const <DeviceOrientation>[
      DeviceOrientation.portraitUp,
    ]),
  );
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  final LaunchOptions options = LaunchOptions.parse(args);

  if (options.selfTestPath != null) {
    await runSelfTest(options.selfTestPath!);
    exit(0);
  }

  final AppServices services = await ProductionBootstrap.create();
  final GlobalKey repaintKey = GlobalKey();
  runApp(BruciApp(services: services, repaintKey: repaintKey));
  // Inicia streams de rede, GPS e pré-carregamento só após o primeiro frame pintar.
  WidgetsBinding.instance.addPostFrameCallback((_) => services.start());

  if (options.screenshotPath != null) {
    await captureAfterFrames(
      repaintKey,
      options.screenshotPath!,
      frames: LaunchOptions.screenshotFrames,
    );
    exit(0);
  }
}
