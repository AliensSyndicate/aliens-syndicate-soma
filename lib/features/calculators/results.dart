import 'package:flutter/material.dart';

import '../../design/ui.dart';
import '../finance/domain/money.dart';
import 'calculations.dart';
import 'copy.dart';

Widget onPanel(Widget child) => Builder(
  builder: (context) => DefaultTextStyle.merge(
    style: Type.body.copyWith(color: context.ink),
    child: IconTheme.merge(
      data: IconThemeData(color: context.forest),
      child: child,
    ),
  ),
);

String number(double value, [int places = 8]) => value >= 1e21
    ? value.toString().replaceAll('.', ',')
    : value
          .toStringAsFixed(places)
          .replaceFirst(RegExp(r'\.?0+$'), '')
          .replaceAll('.', ',');
String percent(double value) => '${number(value, 4)}%';

Widget resultMessage(String title, String description, [Color? color]) =>
    Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Gap.xs,
        children: [
          Text(title, style: Type.lead.copyWith(color: color)),
          Text(description),
        ],
      ),
    );

Widget comparisonResult(
  BuildContext context,
  Comparison result,
  bool promotion,
  String currency,
) {
  String amount(int cents) => money(cents, currency);
  final d = result.difference, value = amount(d.abs()), rate = result.percent;
  final good = context.success, bad = context.error;
  final (title, body, color) = d == 0
      ? (Copy.equal, promotion ? Copy.sameOffer : Copy.samePayment, null)
      : promotion
      ? d > 0
            ? (Copy.good, Copy.benefit(value, percent(rate!)), good)
            : (Copy.bad, Copy.loss(value), bad)
      : d < 0
      ? (Copy.cashWins, Copy.cash(value), good)
      : (Copy.partsWin, Copy.installments(value), good);
  return onPanel(
    panel(context, [
      resultMessage(title, body, color),
      pair(
        promotion ? Copy.fields[Input.total]! : S.cash,
        amount(result.original),
        color: d < 0 ? good : null,
      ),
      pair(
        promotion ? Copy.fields[Input.offer]! : Copy.financed,
        amount(result.alternative),
        color: d > 0
            ? good
            : d < 0
            ? bad
            : null,
      ),
      if (result.count != null)
        pair(
          promotion ? Copy.fields[Input.count]! : Copy.parts,
          '${result.count}',
        ),
      if (result.unit != null)
        pair(
          promotion ? Copy.fields[Input.unit]! : S.partPrice,
          amount(result.unit!),
        ),
      if (promotion && result.count != null) ...[
        pair(Copy.offerUnit, amount(result.promotionalUnit!)),
        pair(Copy.difference, amount(result.unitDifference!)),
      ],
      pair(
        d == 0
            ? Copy.delta
            : d < 0
            ? Copy.extra
            : Copy.saving,
        value,
        color: d < 0
            ? bad
            : d > 0
            ? good
            : null,
      ),
      if (rate != null)
        pair(
          d == 0
              ? Copy.percent
              : d < 0
              ? Copy.increase
              : promotion
              ? Copy.discount
              : Copy.percent,
          percent(rate),
        ),
      if (!promotion) label(context, Copy.nominal),
    ]),
  );
}

Widget financingResult(
  BuildContext context,
  Financing result,
  String currency,
) {
  String amount(int cents) => money(cents, currency);
  return onPanel(
    panel(context, [
      pair(Copy.pay, amount(result.total)),
      pair(Copy.interest, amount(result.interest)),
      LinearProgressIndicator(
        value: result.principal / result.total,
        minHeight: Dim.chart,
        borderRadius: Corners.pill,
        color: InkTone.lime,
        backgroundColor: InkTone.limeSoft,
        semanticsLabel: Copy.fields[Input.principal],
      ),
      pair(Copy.fields[Input.principal]!, amount(result.principal)),
      pair(S.partPrice, amount(result.payment)),
      pair(Copy.parts, '${result.count}'),
      if (result.adjustment != 0)
        label(context, Copy.adjustment(amount(result.adjustment))),
      pair(Copy.monthly, percent(result.monthly * 100)),
      pair(Copy.annual, percent(result.annual * 100)),
      pair(Copy.increase, percent(result.percent)),
      resultMessage(
        Copy.cost,
        Copy.explanation(result.count, amount(result.interest)),
      ),
      label(context, Copy.note),
    ]),
  );
}
