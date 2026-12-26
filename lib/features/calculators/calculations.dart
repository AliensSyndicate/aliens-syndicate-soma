import 'dart:math';

enum Input { unit, count, total, offer, cash, payment, principal, rate }

const maxCents = 999999999999;
void check(bool valid) {
  if (!valid) throw ArgumentError();
}

class Comparison {
  final int original, alternative;
  final int? count, unit;
  Comparison(this.original, this.alternative, this.count, this.unit);
  int get difference => original - alternative;
  double? get percent =>
      original == 0 ? null : difference.abs() * 100 / original;
  int? get promotionalUnit =>
      count == null ? null : (alternative / count!).round();
  int? get unitDifference =>
      count == null ? null : (difference.abs() / count!).round();
}

// O preço por unidade é arredondado só para exibição. O total informado prevalece.
Comparison? compare(Map<Input, num> values, {required bool promotion}) {
  final key = promotion ? Input.unit : Input.payment;
  int? unit = values[key] as int?,
      count = values[Input.count] as int?,
      total = values[Input.total] as int?;
  final other = values[promotion ? Input.offer : Input.cash] as int?;
  check(values.values.every((v) => v >= 0 && v <= maxCents));
  check(count == null || count > 0);
  if (unit != null && count != null) {
    check(unit <= maxCents ~/ count);
    check(total == null || total == unit * count);
    total = unit * count;
  } else if (total != null && count != null) {
    unit = (total / count).round();
  } else if (total != null && unit != null) {
    if (unit == 0) {
      check(total == 0);
    } else {
      check(total > 0 && total % unit == 0);
      count = total ~/ unit;
    }
  }
  if (count != null) values[Input.count] = count;
  if (unit != null) values[key] = unit;
  if (total != null) values[Input.total] = total;
  if (total == null || other == null) return null;
  return Comparison(
    promotion ? total : other,
    promotion ? other : total,
    count,
    unit,
  );
}

/// Posições com o menor preço por unidade; mais de uma quando empatam.
List<int> cheapest(List<({int price, int quantity})> items) {
  var best = <int>[];
  for (final (i, item) in items.indexed) {
    // Multiplicação cruzada: compara sem arredondar.
    final difference = best.isEmpty
        ? -1
        : (BigInt.from(item.price) * BigInt.from(items[best.first].quantity))
              .compareTo(
                BigInt.from(items[best.first].price) *
                    BigInt.from(item.quantity),
              );
    if (difference < 0) {
      best = [i];
    } else if (difference == 0) {
      best.add(i);
    }
  }
  return best;
}

double annualRate(double monthly) => pow(1 + monthly, 12).toDouble() - 1;
double monthlyRate(double annual) => pow(1 + annual, 1 / 12).toDouble() - 1;

// Soma dos fatores de desconto Price, estável inclusive para taxa zero.
double _factor(double rate, int months) {
  double sum = 0;
  for (var i = 0; i < months; i++) {
    sum = (sum + 1) / (1 + rate);
  }
  return sum;
}

class Financing {
  final int principal, payment, count, total;
  final double monthly;
  Financing(this.principal, this.payment, this.count, this.monthly, this.total);
  int get interest => total - principal;
  double get annual => annualRate(monthly);
  double get percent => interest * 100 / principal;
  int get adjustment => total - payment * count;
  Map<String, num> get results => {
    'principalAmount': principal,
    'installmentAmount': payment,
    'installmentCount': count,
    'monthlyEffectiveRate': monthly,
    'annualEffectiveRate': annual,
    'totalAmount': total,
    'totalInterestAmount': interest,
  };
}

Financing? simulate(Map<Input, num> values) {
  int? principal = values[Input.principal] as int?,
      payment = values[Input.payment] as int?,
      count = values[Input.count] as int?;
  double? rate = values[Input.rate]?.toDouble();
  check(principal == null || principal > 0 && principal <= maxCents);
  check(payment == null || payment > 0 && payment <= maxCents);
  check(count == null || count >= 2 && count <= 120);
  check(rate == null || rate >= 0 && annualRate(rate).isFinite);
  if (values.length < 3) return null;
  if (count == null) {
    final matches = [
      for (int i = 2; i <= 120; i++)
        if ((principal! / _factor(rate!, i)).round() == payment) i,
    ];
    check(matches.isNotEmpty);
    if (matches.length > 1) return null;
    count = matches.single;
  }
  if (rate == null) {
    check(payment! * count >= principal!);
    double low = 0, high = payment / principal;
    if (payment * count == principal) {
      rate = 0;
    } else {
      for (int i = 0; i < 100; i++) {
        final mid = (low + high) / 2;
        if (payment * _factor(mid, count) > principal) {
          low = mid;
        } else {
          high = mid;
        }
      }
      rate = (low + high) / 2;
    }
  }
  final factor = _factor(rate, count);
  final inferredPrincipal = principal == null;
  principal ??= (payment! * factor).round();
  check(
    principal > 0 && principal <= maxCents && principal / factor <= maxCents,
  );
  final exact = principal / factor;
  if (!inferredPrincipal && payment != null) check(payment == exact.round());
  final total = payment == null ? (exact * count).round() : payment * count;
  payment ??= exact.round();
  check(payment > 0 && total >= principal && total <= maxCents);
  values.addAll({
    Input.rate: rate,
    Input.count: count,
    Input.principal: principal,
    Input.payment: payment,
  });
  return Financing(principal, payment, count, rate, total);
}

enum Fuel { price, quantity, total }

/// Calcula o campo [missing] a partir dos outros dois: preço e total em
/// centavos, quantidade em milésimos. Null se faltar dado ou passar do limite.
int? solveFuel(Fuel missing, {int? price, int? quantity, int? total}) {
  int? divide(int? value, int scale, int? by) =>
      value == null || by == null || by <= 0
      ? null
      : (value * scale / by).round();
  final result = switch (missing) {
    Fuel.price => divide(total, 1000, quantity),
    Fuel.quantity => divide(total, 1000, price),
    Fuel.total =>
      price == null || quantity == null
          ? null
          : (price * (quantity / 1000)).round(),
  };
  return result == null || result > maxCents ? null : result;
}
