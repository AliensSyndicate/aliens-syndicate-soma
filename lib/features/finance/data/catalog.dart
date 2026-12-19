import 'dart:convert';

import 'package:flutter/services.dart';

const institutionsAsset = 'assets/datas/instituicoes_financeiras_brasil.json';
const brandsAsset = 'assets/datas/bandeiras_cartoes_mundo.json';

/// Instituições e bandeiras mais usadas: aparecem sozinhas antes da busca.
const popularInstitutionCodes = {
  '001',
  '033',
  '104',
  '237',
  '260',
  '077',
  '336',
  '341',
  '756',
  '748',
  '212',
  '290',
  '323',
  '208',
  '422',
  '041',
  '318',
  '623',
  '655',
  '380',
  '121',
  '348',
};
const popularBrandIds = {
  'mastercard',
  'visa',
  'elo',
  'amex',
  'hipercard',
  'diners_club',
};

class CatalogItem {
  final String name;
  final String? code;
  final String search;
  final bool popular;
  const CatalogItem(this.name, this.code, this.search, {this.popular = false});

  /// Como aparece no campo e nas pílulas: "341 - Itaú Unibanco".
  String get label => code == null ? name : '$code - $name';
}

/// Minúsculas e sem acento, para "itau" achar "Itaú".
String foldText(String text) {
  const from = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
  const to = 'aaaaaeeeeiiiiooooouuuucn';
  var out = text.toLowerCase();
  for (var i = 0; i < from.length; i++) {
    out = out.replaceAll(from[i], to[i]);
  }
  return out;
}

final _futures = <String, Future<List<CatalogItem>>>{};
final _ready = <String, List<CatalogItem>>{};

/// Lista já carregada, se houver. Evita espera ao abrir a busca de novo.
List<CatalogItem>? catalogReady(String asset) => _ready[asset];

/// Lê o asset uma vez por execução. Mais usados primeiro, depois em ordem alfabética.
Future<List<CatalogItem>> loadCatalog(String asset) =>
    _futures[asset] ??= rootBundle.loadString(asset).then((raw) {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final list = asset == institutionsAsset
          ? _institutions(json)
          : _brands(json);
      list.sort(
        (a, b) => a.popular != b.popular
            ? (a.popular ? -1 : 1)
            : foldText(a.name).compareTo(foldText(b.name)),
      );
      return _ready[asset] = list;
    });

List<CatalogItem> _institutions(Map<String, dynamic> json) => [
  for (final e in (json['institutions'] as List).cast<Map<String, dynamic>>())
    if (e['displayName'] is String)
      CatalogItem(
        e['displayName'] as String,
        e['bankCode'] as String?,
        foldText(
          '${e['bankCode'] ?? ''} ${e['displayName']} ${e['legalName'] ?? ''}',
        ),
        popular: popularInstitutionCodes.contains(e['bankCode']),
      ),
];

/// Bandeiras com as entradas complementares; os apelidos entram na busca.
List<CatalogItem> _brands(Map<String, dynamic> json) => [
  for (final e in [
    ...(json['brands'] as List),
    ...(json['additionalEntries'] as List),
  ].cast<Map<String, dynamic>>())
    CatalogItem(
      e['name'] as String,
      null,
      foldText('${e['name']} ${(e['aliases'] as List).join(' ')}'),
      popular: popularBrandIds.contains(e['id']),
    ),
];
