import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../foundation.dart';
import 'card_preview.dart';

typedef WalletCardItem = ({String name, String brand});

// Paleta fixa de couro marrom escuro inspirada na carteira de referência.
abstract final class _Leather {
  static const edge = Color(0xFF23130A),
      deep = Color(0xFF341C10),
      mid = Color(0xFF4C2B19),
      sheen = Color(0xFF633B24),
      interior = Color(0xFF1A0D07),
      lipHighlight = Color(0xFF8E6345),
      stitch = Color(0xFFA97E5B),
      stitchShadow = Color(0xFF1C0E07),
      textLabel = Color(0xCFCAB098),
      textAmount = Color(0xE8ECDAC7),
      engraveDark = Color(0xE0110703),
      engraveLight = Color(0x58A67754),
      slotBg = Color(0x40140905),
      slotRim = Color(0x369B6E4C),
      negativeText = Color(0xDCE09288),
      positiveChip = Color(0xD8A2C982);

  // Sombra dupla (fenda escura em cima, realce quente embaixo) para simular gravação no couro.
  static const List<Shadow> engrave = [
    Shadow(color: engraveDark, offset: Offset(0, -0.9), blurRadius: 0.9),
    Shadow(color: engraveLight, offset: Offset(0, 0.9), blurRadius: 0.6),
  ];

  static const List<Shadow> engraveDeep = [
    Shadow(color: engraveDark, offset: Offset(0, -1.2), blurRadius: 1.4),
    Shadow(color: engraveLight, offset: Offset(0, 1.1), blurRadius: 0.8),
  ];
}

/// Card visual de saldo em formato de carteira de couro, sem ações de toque.
class WalletBalanceCard extends StatelessWidget {
  final String title, date, amount;
  final String expensesLabel, expensesValue;
  final String incomesLabel, incomesValue;
  final bool negative;
  final List<WalletCardItem> cards;
  const WalletBalanceCard({
    super.key,
    required this.title,
    required this.date,
    required this.amount,
    required this.expensesLabel,
    required this.expensesValue,
    required this.incomesLabel,
    required this.incomesValue,
    required this.negative,
    this.cards = const [],
  });

  @override
  Widget build(BuildContext context) {
    final shown = cards.take(3).toList();
    final hasCards = shown.isNotEmpty;
    final backWallTop = switch (shown.length) {
      0 => 0.0,
      1 => 14.0,
      2 => 18.0,
      _ => 22.0,
    };
    final pocketEdgeTop = switch (shown.length) {
      0 => 18.0,
      1 => 30.0,
      2 => 40.0,
      _ => 50.0,
    };
    const pocketDip = 22.0;
    const pocketHeight = 156.0;
    const cardInset = 18.0;
    const cardStep = 13.0;
    final totalHeight = pocketEdgeTop + pocketHeight;

    return SizedBox(
      height: totalHeight,
      width: double.infinity,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Parede traseira de couro e sombra interna da abertura.
          Positioned.fill(
            top: backWallTop,
            child: CustomPaint(
              painter: _WalletBackPainter(empty: !hasCards),
            ),
          ),
          // Até 3 cartões empilhados (de trás para a frente) dentro da carteira.
          for (final (i, card) in shown.indexed)
            Positioned(
              top: i * cardStep,
              left: cardInset,
              right: cardInset,
              height: pocketEdgeTop + pocketDip + 28,
              child: _WalletCardSlice(
                card: card,
                isFront: i == shown.length - 1,
                isMiddle: shown.length >= 2 && i == shown.length - 2,
              ),
            ),
          // Bolso frontal curvo de couro com costura e conteúdo do saldo.
          Positioned(
            top: pocketEdgeTop,
            left: 0,
            right: 0,
            bottom: 0,
            child: CustomPaint(
              painter: const _WalletFrontPainter(dip: pocketDip),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  Gap.xl,
                  pocketDip + Gap.l,
                  Gap.xl,
                  Gap.l,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisAlignment: MainAxisAlignment.end,
                  spacing: Gap.s,
                  children: [
                    Row(
                      spacing: Gap.s,
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Type.small.copyWith(
                              color: _Leather.textLabel,
                              fontWeight: Weight.semibold,
                              letterSpacing: 0.5,
                              shadows: _Leather.engrave,
                            ),
                          ),
                        ),
                        Text(
                          date,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Type.small.copyWith(
                            color: _Leather.textLabel,
                            fontWeight: Weight.medium,
                            letterSpacing: 0.3,
                            shadows: _Leather.engrave,
                          ),
                        ),
                      ],
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        negative ? '- $amount' : amount,
                        style: Type.hero
                            .merge(Type.digits)
                            .copyWith(
                              color: negative
                                  ? _Leather.negativeText
                                  : _Leather.textAmount,
                              fontWeight: Weight.semibold,
                              letterSpacing: -0.3,
                              shadows: _Leather.engraveDeep,
                            ),
                      ),
                    ),
                    Wrap(
                      spacing: Gap.s,
                      runSpacing: Gap.xs,
                      children: [
                        _WalletChip(
                          label: expensesLabel,
                          value: '- $expensesValue',
                          color: _Leather.negativeText,
                        ),
                        _WalletChip(
                          label: incomesLabel,
                          value: '+ $incomesValue',
                          color: _Leather.positiveChip,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WalletChip extends StatelessWidget {
  final String label, value;
  final Color color;
  const _WalletChip({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$label: $value',
    excludeSemantics: true,
    child: ClipRRect(
      borderRadius: Corners.pill,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: _Leather.slotBg,
          border: Border(
            top: BorderSide(color: _Leather.engraveDark, width: 0.8),
            bottom: BorderSide(color: _Leather.slotRim, width: 0.8),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Gap.s,
            vertical: Gap.xs,
          ),
          child: Text(
            value,
            maxLines: 1,
            style: Type.small
                .merge(Type.digits)
                .copyWith(
                  fontSize: TypeSize.mini + 2,
                  height: 1,
                  fontWeight: Weight.semibold,
                  color: color,
                  letterSpacing: 0.2,
                  shadows: _Leather.engrave,
                ),
          ),
        ),
      ),
    ),
  );
}

class _WalletCardSlice extends StatelessWidget {
  final WalletCardItem card;
  final bool isFront, isMiddle;
  const _WalletCardSlice({
    required this.card,
    required this.isFront,
    required this.isMiddle,
  });

  @override
  Widget build(BuildContext context) {
    final logo = brandLogo(card.brand);
    final base = brandColor(card.brand);
    return CustomPaint(
      painter: _CardSlicePainter(base, striped: isMiddle),
      child: isFront
          ? Padding(
              padding: const EdgeInsets.fromLTRB(Gap.l, Gap.s - 2, Gap.l, 0),
              child: Align(
                alignment: Alignment.topCenter,
                child: SizedBox(
                  height: 22,
                  child: Row(
                    spacing: Gap.s,
                    children: [
                      if (logo != null)
                        SizedBox(
                          width: 40,
                          height: 20,
                          child: SvgPicture.asset(
                            'assets/brands/$logo.svg',
                            alignment: Alignment.centerLeft,
                          ),
                        )
                      else if (card.brand.isNotEmpty)
                        Text(
                          card.brand.toUpperCase(),
                          maxLines: 1,
                          style: Type.small.copyWith(
                            color: InkTone.white,
                            fontWeight: Weight.bold,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      const Spacer(),
                      if (card.name.isNotEmpty)
                        Flexible(
                          child: Text(
                            card.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                            style: Type.small.copyWith(
                              color: InkTone.white.withValues(alpha: .9),
                              fontWeight: Weight.semibold,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            )
          : null,
    );
  }
}

class _CardSlicePainter extends CustomPainter {
  final Color color;
  final bool striped;
  const _CardSlicePainter(this.color, {this.striped = false});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndCorners(
      rect,
      topLeft: const Radius.circular(14),
      topRight: const Radius.circular(14),
    );
    final path = Path()..addRRect(rrect);
    canvas.drawPath(
      path.shift(const Offset(0, -1)),
      Paint()
        ..color = InkTone.scrim.withValues(alpha: .28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.save();
    canvas.clipPath(path);
    final gradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color.lerp(color, InkTone.white, .14)!,
        color,
        Color.lerp(color, InkTone.forest, .22)!,
      ],
      stops: const [0, .48, 1],
    );
    canvas.drawRect(rect, Paint()..shader = gradient.createShader(rect));
    if (striped) {
      final stripePaint = Paint()
        ..color = InkTone.white.withValues(alpha: .16)
        ..strokeWidth = 2;
      for (var i = 0; i < 6; i++) {
        final x = size.width * .62 + i * 11;
        canvas.drawLine(Offset(x, 0), Offset(x + 8, 22), stripePaint);
      }
    }
    canvas.restore();
    // Friso claro superior para destacar cada cartão do vizinho.
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = InkTone.white.withValues(alpha: .28),
    );
  }

  @override
  bool shouldRepaint(_CardSlicePainter old) =>
      old.color != color || old.striped != striped;
}

class _WalletBackPainter extends CustomPainter {
  final bool empty;
  const _WalletBackPainter({required this.empty});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(24));
    final path = Path()..addRRect(rrect);
    canvas.drawPath(
      path.shift(const Offset(0, 6)),
      Paint()
        ..color = const Color(0x2E000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    final backGradient = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [_Leather.mid, _Leather.deep, _Leather.edge],
      stops: [0, .25, 1],
    );
    canvas.drawPath(path, Paint()..shader = backGradient.createShader(rect));
    // Cavidade escura do interior da carteira.
    final cavityRect = Rect.fromLTWH(8, 6, size.width - 16, size.height - 16);
    canvas.drawRRect(
      RRect.fromRectAndRadius(cavityRect, const Radius.circular(18)),
      Paint()
        ..color = empty
            ? _Leather.interior.withValues(alpha: .85)
            : _Leather.interior,
    );
    _drawStitchPath(
      canvas,
      Path()..addRRect(
        RRect.fromRectAndRadius(rect.deflate(4.5), const Radius.circular(20)),
      ),
    );
  }

  @override
  bool shouldRepaint(_WalletBackPainter old) => old.empty != empty;
}

class _WalletFrontPainter extends CustomPainter {
  final double dip;
  const _WalletFrontPainter({required this.dip});

  Path _pocketPath(Size size, {double inset = 0}) {
    final w = size.width;
    final h = size.height;
    final r = max(0.0, 22.0 - inset);
    final top = inset;
    final left = inset;
    final right = w - inset;
    final bottom = h - inset;
    // Curva côncava suave no topo, fiel ao bolso da carteira de referência.
    return Path()
      ..moveTo(left, top + 6)
      ..quadraticBezierTo(w / 2, top + dip * 2, right, top + 6)
      ..lineTo(right, bottom - r)
      ..arcToPoint(Offset(right - r, bottom), radius: Radius.circular(r))
      ..lineTo(left + r, bottom)
      ..arcToPoint(Offset(left, bottom - r), radius: Radius.circular(r))
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final path = _pocketPath(size);
    // Sombra suave projetada pelo bolso frontal sobre os cartões.
    canvas.drawPath(
      path.shift(const Offset(0, -3)),
      Paint()
        ..color = const Color(0x66000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    canvas.save();
    canvas.clipPath(path);
    final baseGradient = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [_Leather.mid, _Leather.deep, _Leather.edge],
      stops: [0, .62, 1],
    );
    canvas.drawRect(rect, Paint()..shader = baseGradient.createShader(rect));
    // Brilho radial discreto no centro do couro para dar volume.
    final sheen = RadialGradient(
      center: const Alignment(-0.2, -0.35),
      radius: 1.05,
      colors: [_Leather.sheen.withValues(alpha: .65), InkTone.transparent],
    );
    canvas.drawRect(rect, Paint()..shader = sheen.createShader(rect));
    _drawGrain(canvas, size);
    canvas.restore();

    // Realce chanfrado sutil na borda superior curva do bolso.
    final lipPath = Path()
      ..moveTo(1, 6.5)
      ..quadraticBezierTo(size.width / 2, dip * 2 + 0.5, size.width - 1, 6.5);
    canvas.drawPath(
      lipPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = _Leather.lipHighlight.withValues(alpha: .55),
    );
    // Costura pespontada em todo o contorno do bolso frontal.
    _drawStitchPath(canvas, _pocketPath(size, inset: 6));
  }

  // Textura determinística de grão de couro sem custo de animação.
  void _drawGrain(Canvas canvas, Size size) {
    final rng = Random(42);
    final dark = Paint()..color = const Color(0x16000000);
    final light = Paint()..color = const Color(0x0AFFFFFF);
    const count = 420;
    for (var i = 0; i < count; i++) {
      final x = rng.nextDouble() * size.width;
      final y = rng.nextDouble() * size.height;
      final r = 0.6 + rng.nextDouble() * 1.1;
      canvas.drawCircle(Offset(x, y), r, i.isEven ? dark : light);
    }
  }

  @override
  bool shouldRepaint(_WalletFrontPainter old) => old.dip != dip;
}

void _drawStitchPath(Canvas canvas, Path path) {
  const dash = 4.2;
  const gap = 3.2;
  final shadow = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6
    ..strokeCap = StrokeCap.round
    ..color = _Leather.stitchShadow.withValues(alpha: .7);
  final thread = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.15
    ..strokeCap = StrokeCap.round
    ..color = _Leather.stitch.withValues(alpha: .82);
  for (final metric in path.computeMetrics()) {
    for (var d = 0.0; d < metric.length; d += dash + gap) {
      final seg = metric.extractPath(d, min(d + dash, metric.length));
      canvas.drawPath(seg.shift(const Offset(0, .7)), shadow);
      canvas.drawPath(seg, thread);
    }
  }
}
