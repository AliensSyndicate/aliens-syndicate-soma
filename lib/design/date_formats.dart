import 'package:intl/intl.dart';

String shortDate(DateTime d) => DateFormat('dd/MM/yyyy', 'pt_BR').format(d);
String monthName(DateTime d) =>
    toBeginningOfSentenceCase(DateFormat('MMMM yyyy', 'pt_BR').format(d));
