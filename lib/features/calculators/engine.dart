import 'dart:math';

class Quote {
  final int first, last, total;
  const Quote(this.first, this.last, this.total);
}

int discount(int price, int first, int second) {
  if (price <= 0 || [first, second].any((v) => v < 0 || v > 10000)) {
    throw ArgumentError();
  }
  final product =
      BigInt.from(price) *
      BigInt.from(10000 - first) *
      BigInt.from(10000 - second);
  return ((product + BigInt.from(50000000)) ~/ BigInt.from(100000000)).toInt();
}

int bundle(int unit, int take, int pay) {
  if (unit <= 0 || take < 1 || pay < 1 || pay > take) throw ArgumentError();
  return unit * pay;
}

double unitCost(int price, double size, int packs) {
  if (price <= 0 || size <= 0 || !size.isFinite || packs < 1) {
    throw ArgumentError();
  }
  return price / (size * packs);
}

int cost(int parts, int value) {
  if (parts < 2 || parts > 120 || value <= 0) throw ArgumentError();
  return parts * value;
}

Quote finance({
  required int amount,
  required int down,
  required int charges,
  required int months,
  required int rate,
  required bool sac,
}) {
  if (amount <= down ||
      down < 0 ||
      charges < 0 ||
      months < 2 ||
      months > 120 ||
      rate < 0 ||
      rate > 10000) {
    throw ArgumentError();
  }
  final principal = amount - down;
  final r = rate / 10000;
  final fixed =
      (r == 0 ? principal / months : principal * r / (1 - pow(1 + r, -months)))
          .round();
  var balance = principal, total = down + charges, first = 0, last = 0;
  for (var i = 0; i < months; i++) {
    final interest = (balance * r).round();
    final amortization = i == months - 1
        ? balance
        : sac
        ? principal ~/ months + (i < principal % months ? 1 : 0)
        : (fixed - interest).clamp(0, balance);
    last = interest + amortization;
    if (i == 0) first = last;
    total += last;
    balance -= amortization;
  }
  return Quote(first, last, total);
}
