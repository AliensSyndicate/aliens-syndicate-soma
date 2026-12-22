import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';

int _now() => DateTime.now().microsecondsSinceEpoch;
String _id() => const Uuid().v4();

int? parseQuantity(String raw) {
  final parts = raw.trim().replaceAll(',', '.').split('.');
  if (!RegExp(r'^\d{1,5}([.,]\d{1,3})?$').hasMatch(raw.trim())) return null;
  final n =
      int.parse(parts.first) * 1000 +
      (parts.length == 2 ? int.parse(parts.last.padRight(3, '0')) : 0);
  return n > 0 ? n : null;
}

class CartLine {
  final String name, id;
  final String? barcode, format;
  final int units, price, created, updated;
  final bool expense;
  // Vendido por quilo: a quantidade é o peso em kg e o preço é por kg.
  final bool weight;
  // Unidade impressa na nota; sem ela vale kg ou un.
  final String? unit;
  // Valor impresso na nota, que prevalece sobre quantidade vezes preço.
  final int? total;
  CartLine(
    this.name,
    int quantity,
    this.price, {
    this.expense = false,
    this.weight = false,
    this.unit,
    this.total,
    int? milli,
    String? id,
    this.barcode,
    this.format,
    int? created,
    int? updated,
  }) : units = milli ?? quantity * 1000,
       id = id ?? _id(),
       created = created ?? _now(),
       updated = updated ?? _now() {
    if (name.trim().isEmpty ||
        units <= 0 ||
        units >= 100000000 ||
        price < 0 ||
        price > 999999999999 ||
        (total ?? 0) < 0) {
      throw ArgumentError();
    }
  }
  CartLine withUnits(int value) => CartLine(
    name,
    1,
    price,
    milli: value,
    id: id,
    created: created,
    barcode: barcode,
    format: format,
    weight: weight,
    expense: expense,
    unit: unit,
    // O valor da nota acompanha a nova quantidade, mantendo os descontos.
    total: total == null
        ? null
        : ((BigInt.from(total!) * BigInt.from(value) +
                      BigInt.from(units ~/ 2)) ~/
                  BigInt.from(units))
              .toInt(),
  );
  String get quantity =>
      '${units ~/ 1000},${(units % 1000).toString().padLeft(3, '0')}'
          .replaceFirst(RegExp(r',?0+$'), '');
  // Arredonda meio centavo para cima por produto, sem multiplicar valores grandes.
  int get subtotal =>
      total ?? units ~/ 1000 * price + ((units % 1000) * price + 500) ~/ 1000;
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'units': units,
    'price': price,
    'expense': expense,
    'weight': weight,
    if (unit != null) 'unit': unit,
    if (total != null) 'total': total,
    'barcode': barcode,
    'format': format,
    'created': created,
    'updated': updated,
  };
  factory CartLine.read(Map<String, dynamic> j) => CartLine(
    j['name'],
    j['quantity'] ?? 1,
    j['price'],
    milli: j['units'],
    expense: j['expense'] ?? false,
    weight: j['weight'] ?? false,
    unit: j['unit'],
    total: j['total'],
    id: j['id'],
    barcode: j['barcode'],
    format: j['format'],
    created: j['created'],
    updated: j['updated'],
  );
}

class Cart {
  final String id, name, userId;
  final int created, updated;
  final int? budget;
  final List<CartLine> items;
  // Data de emissão da nota fiscal que preencheu o carrinho.
  final DateTime? purchased;
  // Desconto geral das notas, abatido do total sem ser rateado entre os itens.
  final int discount;
  Cart(
    this.name, {
    String? id,
    int? created,
    int? updated,
    this.userId = 'local',
    this.budget,
    this.purchased,
    this.discount = 0,
    List<CartLine>? items,
  }) : id = id ?? _id(),
       created = created ?? _now(),
       updated = updated ?? _now(),
       items = items ?? [] {
    if (name.trim().isEmpty || (budget ?? 0) < 0 || discount < 0) {
      throw ArgumentError();
    }
  }
  Cart renamed(String name, int? budget) => Cart(
    name,
    id: id,
    created: created,
    userId: userId,
    budget: budget,
    purchased: purchased,
    discount: discount,
    items: items,
  );
  Cart dated(DateTime date) => Cart(
    name,
    id: id,
    created: created,
    userId: userId,
    budget: budget,
    purchased: date,
    discount: discount,
    items: items,
  );
  Cart withItems(List<CartLine> lines) => Cart(
    name,
    id: id,
    created: created,
    userId: userId,
    budget: budget,
    purchased: purchased,
    // Sem itens não sobra compra para descontar.
    discount: lines.isEmpty ? 0 : discount,
    items: lines,
  );
  Cart discounted(int value) => Cart(
    name,
    id: id,
    created: created,
    userId: userId,
    budget: budget,
    purchased: purchased,
    discount: value,
    items: items,
  );
  int get expenses =>
      items.where((i) => i.expense).fold(0, (sum, i) => sum + i.subtotal);
  int get purchases =>
      items.where((i) => !i.expense).fold(0, (sum, i) => sum + i.subtotal);
  // Produto por quilo conta como um item, seja qual for o peso.
  int get quantity => items.fold(
    0,
    (sum, item) => sum + (item.weight ? 1 : item.units ~/ 1000),
  );
  int get total => max(0, expenses + purchases - discount);
  int? get balance => budget == null ? null : budget! - total;
  int? get usagePercent => (budget ?? 0) == 0
      ? null
      : ((BigInt.from(total) * BigInt.from(100)) ~/ BigInt.from(budget!))
            .toInt();
  Map<String, dynamic> toJson() => {
    'id': id,
    'userId': userId,
    'name': name,
    'created': created,
    'updated': updated,
    'budget': budget,
    if (discount > 0) 'discount': discount,
    if (purchased != null) 'purchased': purchased!.toIso8601String(),
    'items': [
      for (final i in items) {...i.toJson(), 'cartId': id},
    ],
  };
  factory Cart.read(Map<String, dynamic> j) => Cart(
    j['name'],
    id: j['id'],
    userId: j['userId'] ?? 'local',
    created: j['created'],
    updated: j['updated'] ?? j['created'],
    budget: j['updated'] == null && j['budget'] == 0 ? null : j['budget'],
    purchased: DateTime.tryParse(j['purchased'] ?? ''),
    discount: j['discount'] ?? 0,
    items: [for (final i in j['items'] ?? []) CartLine.read(i)],
  );
}

/// O catálogo e o carrinho são gravados juntos no box local do usuário.
class CartStore extends ChangeNotifier {
  final Box<String>? box;
  final String userId;
  final carts = <Cart>[];
  final _catalog = <String, CartLine>{};
  CartStore([this.box, this.userId = 'local']) {
    if (box == null) return;
    for (final key in box!.keys) {
      try {
        final data = jsonDecode(box!.get(key)!);
        if (key.toString().startsWith('product:')) {
          final p = CartLine.read(data);
          _catalog[p.barcode!] = p;
        } else {
          carts.add(Cart.read(data));
        }
      } on Object {
        continue;
      }
    }
    carts.sort((a, b) => a.created.compareTo(b.created));
  }
  CartLine? lookup(String code) => _catalog[code];
  Cart? find(String? id) => carts.where((c) => c.id == id).firstOrNull;
  Future<void> save(Cart cart, {CartLine? product}) async {
    final writes = {cart.id: jsonEncode(cart.toJson())};
    CartLine? record;
    if (product != null && product.barcode != null) {
      final code = product.barcode!;
      final old = lookup(code);
      record = CartLine(
        product.name,
        1,
        product.price,
        id: old?.id,
        created: old?.created,
        barcode: code,
        format: product.format,
        weight: product.weight,
      );
      writes['product:$code'] = jsonEncode(record.toJson());
    }
    await box?.putAll(writes);
    if (record != null) _catalog[record.barcode!] = record;
    final index = carts.indexWhere((c) => c.id == cart.id);
    if (index < 0) {
      carts.add(cart);
    } else {
      carts[index] = cart;
    }
    notifyListeners();
  }

  Future<void> clear() async {
    await box?.clear();
    carts.clear();
    _catalog.clear();
    notifyListeners();
  }

  Future<void> remove(String id) async {
    await box?.delete(id);
    carts.removeWhere((c) => c.id == id);
    notifyListeners();
  }
}
