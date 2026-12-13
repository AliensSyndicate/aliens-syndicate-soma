/// Tolerant readers for loosely typed maps coming from storage or the cloud.
extension MapReader on Map<String, dynamic> {
  String str(String key, [String fallback = '']) => (this[key] as String?) ?? fallback;

  String? strOrNull(String key) => this[key] as String?;

  double dbl(String key, [double fallback = 0]) => (this[key] as num?)?.toDouble() ?? fallback;

  double? dblOrNull(String key) => (this[key] as num?)?.toDouble();

  int integer(String key, [int fallback = 0]) => (this[key] as num?)?.toInt() ?? fallback;

  int? intOrNull(String key) => (this[key] as num?)?.toInt();

  bool boolean(String key, [bool fallback = false]) => (this[key] as bool?) ?? fallback;

  DateTime time(String key) => DateTime.fromMillisecondsSinceEpoch(integer(key));

  DateTime? timeOrNull(String key) {
    final int? ms = intOrNull(key);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  List<String> strings(String key) =>
      ((this[key] as List<dynamic>?) ?? const <dynamic>[]).cast<String>().toList();

  Map<String, dynamic>? mapOrNull(String key) {
    final Object? value = this[key];
    if (value is Map) return Map<String, dynamic>.from(value);
    return null;
  }
}
