import 'package:intl/intl.dart';

String shortDate(DateTime d) => DateFormat('dd/MM/yyyy', 'pt_BR').format(d);
String monthName(DateTime d) =>
    toBeginningOfSentenceCase(DateFormat('MMMM yyyy', 'pt_BR').format(d));

DateTime? parseInputDate(String text) {
  if (!RegExp(r'^\d{2}/\d{2}/\d{4}$').hasMatch(text)) return null;
  final parts = text.split('/').map(int.parse).toList();
  final date = DateTime(parts[2], parts[1], parts[0]);
  if (date.year < 1900 ||
      date.year > 2200 ||
      date.day != parts[0] ||
      date.month != parts[1] ||
      date.year != parts[2]) {
    return null;
  }
  return date;
}
