import 'dart:convert';

import 'package:hive_flutter/hive_flutter.dart';

import 'calculations.dart';

class FinancingSimulation {
  final Map<String, dynamic> data;
  FinancingSimulation(this.data);
  String get id => data['id'];
  String? get name => data['name'];
  // Registros sem o campo são financiamentos, o único tipo salvo antes.
  int get mode => data['mode'] ?? 1;
  bool get annual => data['interestRatePeriod'] == 'annual';
  DateTime get updated => DateTime.parse(data['updatedAt']).toLocal();
  Map<Input, String> get inputs => {
    for (final e in (data['inputs'] as Map).entries)
      Input.values.byName(e.key): e.value,
  };
  bool changed(Financing? result) =>
      data['calculationVersion'] != 1 ||
      result == null ||
      result.results.entries.any((e) => data[e.key] != e.value);
}

class FinancingSimulationRepository {
  final Box<String> box;
  final String currency;
  FinancingSimulationRepository(this.box, this.currency);
  String get prefix => 'simulation/$currency/';
  List<FinancingSimulation> recent([int mode = 1]) =>
      [
          for (final key in box.keys.whereType<String>().where(
            (k) => k.startsWith(prefix),
          ))
            FinancingSimulation(jsonDecode(box.get(key)!)),
        ].where((item) => item.mode == mode).toList()
        ..sort((a, b) => b.updated.compareTo(a.updated));
  Future<void> delete(FinancingSimulation item) => box.delete(item.id);
  Future<void> restore(FinancingSimulation item) =>
      box.put(item.id, jsonEncode(item.data));

  /// Comparações guardam só o que foi digitado; o resultado é recalculado.
  Future<FinancingSimulation> saveComparison(
    int mode,
    Map<Input, String> inputs, {
    FinancingSimulation? previous,
  }) async {
    final now = DateTime.now().toUtc();
    final item = FinancingSimulation({
      'id': previous?.id ?? '$prefix${now.microsecondsSinceEpoch}',
      'userId': box.name,
      'currency': currency,
      'mode': mode,
      'createdAt': previous?.data['createdAt'] ?? now.toIso8601String(),
      'updatedAt': now.toIso8601String(),
      'inputs': {for (final e in inputs.entries) e.key.name: e.value},
    });
    await restore(item);
    return item;
  }

  Future<FinancingSimulation> save(
    Financing result,
    Map<Input, String> inputs,
    String name,
    bool annual, {
    FinancingSimulation? previous,
  }) async {
    final now = DateTime.now().toUtc();
    final item = FinancingSimulation({
      'id': previous?.id ?? '$prefix${now.microsecondsSinceEpoch}',
      'userId': box.name,
      'currency': currency,
      'name': name.trim().isEmpty ? null : name.trim(),
      'createdAt': previous?.data['createdAt'] ?? now.toIso8601String(),
      'updatedAt': now.toIso8601String(),
      'interestRatePeriod': annual ? 'annual' : 'monthly',
      'interestRate': annual ? result.annual : result.monthly,
      'amortizationMethod': 'Price',
      'calculationVersion': 1,
      ...result.results,
      'inputs': {for (final e in inputs.entries) e.key.name: e.value},
    });
    await restore(item);
    return item;
  }
}
