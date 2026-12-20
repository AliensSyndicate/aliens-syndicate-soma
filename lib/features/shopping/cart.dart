import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';

class CartLine {
  final String name;
  final int quantity, price;

  /// Despesa do mês trazida dos lançamentos; não é um item de compra.
  final bool expense;
  CartLine(this.name, this.quantity, this.price, {this.expense = false}) {
    if (name.trim().isEmpty || quantity < 1 || quantity > 99999 || price <= 0) {
      throw ArgumentError();
    }
  }
  int get subtotal => quantity * price;
  Map<String, dynamic> toJson() => {
    'name': name,
    'quantity': quantity,
    'price': price,
    'expense': expense,
  };
  factory CartLine.read(Map<String, dynamic> j) => CartLine(
    j['name'],
    j['quantity'],
    j['price'],
    expense: j['expense'] ?? false,
  );
}

class Cart {
  final String id, name;
  final int created;
  final int budget;
  final List<CartLine> items;
  Cart(
    this.name, {
    String? id,
    int? created,
    this.budget = 0,
    List<CartLine>? items,
  }) : id = id ?? const Uuid().v4(),
       created = created ?? DateTime.now().microsecondsSinceEpoch,
       items = items ?? [];
  Cart renamed(String name, int budget) =>
      Cart(name, id: id, created: created, budget: budget, items: items);
  int get expenses =>
      items.where((i) => i.expense).fold(0, (sum, i) => sum + i.subtotal);
  int get purchases =>
      items.where((i) => !i.expense).fold(0, (sum, i) => sum + i.subtotal);
  int get total => expenses + purchases;
  int get balance => budget - total;
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'created': created,
    'budget': budget,
    'items': [for (final i in items) i.toJson()],
  };
  factory Cart.read(Map<String, dynamic> j) => Cart(
    j['name'],
    id: j['id'],
    created: j['created'],
    budget: j['budget'] ?? 0,
    items: [for (final i in j['items'] ?? const []) CartLine.read(i)],
  );
}

/// Carrinhos ficam só neste aparelho, em um box próprio que nunca é sincronizado.
class CartStore extends ChangeNotifier {
  final Box<String>? box;
  final List<Cart> carts;
  CartStore([this.box])
    : carts = [
        if (box != null)
          for (final raw in box.values)
            if (_decode(raw) case final cart?) cart,
      ]..sort((a, b) => a.created.compareTo(b.created));

  static Cart? _decode(String raw) {
    try {
      return Cart.read(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  Cart? find(String? id) => carts.where((c) => c.id == id).firstOrNull;

  Future<void> save(Cart cart) async {
    final position = carts.indexWhere((c) => c.id == cart.id);
    await box?.put(cart.id, jsonEncode(cart.toJson()));
    if (position < 0) {
      carts.add(cart);
    } else {
      carts[position] = cart;
    }
    notifyListeners();
  }

  Future<void> remove(String id) async {
    await box?.delete(id);
    carts.removeWhere((c) => c.id == id);
    notifyListeners();
  }
}
