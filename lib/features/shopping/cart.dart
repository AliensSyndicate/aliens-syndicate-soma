class CartLine {
  final int quantity, price;
  CartLine(this.quantity, this.price) {
    if (quantity < 1 || quantity > 99999 || price <= 0) throw ArgumentError();
  }
  int get subtotal => quantity * price;
}

class Cart {
  final items = <CartLine>[];
  int? budget;
  int get total => items.fold(0, (sum, item) => sum + item.subtotal);
  int? get remaining => budget == null ? null : budget! - total;
  void clear() {
    items.clear();
    budget = null;
  }
}
