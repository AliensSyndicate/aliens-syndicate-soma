// Abre o app com o mock do calendário, em uma caixa separada dos seus dados:
// flutter run -d <aparelho> -t tool/calendar/mock_main.dart
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:soma/features/finance/data/store.dart';
import 'package:soma/main.dart';

import '../../test/support/calendar_mock.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await Hive.initFlutter();
  final box = await Hive.openBox<String>('mock_calendar');
  await box.clear();
  final store = Store(box);
  await seedCalendarMock(store, DateTime.now());
  runApp(Soma(store));
}
