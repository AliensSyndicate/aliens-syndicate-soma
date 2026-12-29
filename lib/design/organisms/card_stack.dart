import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../foundation.dart';
import 'card_preview.dart';

typedef StackedCard = ({
  String title,
  String amount,
  String brand,
  String bank,
  String holder,
  String last,
  String expiry,
  String closing,
  String due,
  VoidCallback onTap,
  bool selected,
});

/// Proporção real de cartão ID-1 (85,60 × 53,98 mm).
const _cardAspect = 53.98 / 85.60;

/// Cartões empilhados em carteira: os de trás mostram 1/3 da altura e o da frente exibe todos os dados.
class CardStack extends StatelessWidget {
  final List<StackedCard> cards;
  const CardStack(this.cards, {super.key});

  @override
  Widget build(BuildContext context) {
    if (cards.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        final cardHeight = width * _cardAspect;
        final step = cardHeight / 3;
        final totalHeight = step * (cards.length - 1) + cardHeight;
        return SizedBox(
          height: totalHeight,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              for (final (i, card) in cards.indexed)
                Positioned(
                  top: step * i,
                  left: 0,
                  right: 0,
                  height: cardHeight,
                  child: _Face(
                    card,
                    step: step,
                    isFront: i == cards.length - 1,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Face extends StatelessWidget {
  final StackedCard card;
  final double step;
  final bool isFront;
  const _Face(this.card, {required this.step, required this.isFront});

  @override
  Widget build(BuildContext context) {
    final logo = brandLogo(card.brand);
    final baseColor = brandColor(card.brand);
    final muted = InkTone.white.withValues(alpha: .72);
    // Transformação única no card inteiro para fundo, borda, logo e todos os dados compartilharem o mesmo ângulo.
    return Semantics(
      button: true,
      selected: card.selected,
      child: Transform(
        alignment: Alignment.topCenter,
        transform: Matrix4.identity()
          ..setEntry(3, 2, .001)
          ..rotateX(.26),
        child: GestureDetector(
          onTap: card.onTap,
          child: CustomPaint(
            painter: _FacePainter(baseColor, card.selected),
            child: ClipRRect(
              borderRadius: Corners.card,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Gap.l),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: step,
                      child: Row(
                        spacing: Gap.m,
                        children: [
                          SizedBox(
                            width: 48,
                            height: 30,
                            child: logo == null
                                ? FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: _text(card.brand),
                                  )
                                : SvgPicture.asset(
                                    'assets/brands/$logo.svg',
                                    alignment: Alignment.centerLeft,
                                  ),
                          ),
                          Expanded(child: _text(card.title)),
                          if (card.amount.isNotEmpty)
                            Text(
                              card.amount,
                              maxLines: 1,
                              style: Type.body
                                  .merge(Type.digits)
                                  .copyWith(
                                    fontWeight: Weight.bold,
                                    color: InkTone.white,
                                  ),
                            ),
                        ],
                      ),
                    ),
                    if (isFront)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: Gap.l),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisAlignment: MainAxisAlignment.end,
                            spacing: Gap.s,
                            children: [
                              if (card.bank.isNotEmpty || card.holder.isNotEmpty)
                                Row(
                                  spacing: Gap.s,
                                  children: [
                                    if (card.holder.isNotEmpty)
                                      Expanded(
                                        child: Text(
                                          card.holder.toUpperCase(),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Type.small.copyWith(
                                            color: muted,
                                            fontWeight: Weight.bold,
                                            letterSpacing: .6,
                                          ),
                                        ),
                                      ),
                                    if (card.bank.isNotEmpty)
                                      Flexible(
                                        child: Text(
                                          card.bank,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.end,
                                          style: Type.small.copyWith(
                                            color: muted,
                                            fontWeight: Weight.medium,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              if (card.last.isNotEmpty)
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    '••••  ••••  ••••  ${card.last}',
                                    maxLines: 1,
                                    style: Type.lead
                                        .merge(Type.digits)
                                        .copyWith(
                                          color: InkTone.white,
                                          letterSpacing: 1.5,
                                        ),
                                  ),
                                ),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                spacing: Gap.l,
                                children: [
                                  if (card.closing.isNotEmpty)
                                    _meta('FECHA', 'Dia ${card.closing}', muted),
                                  if (card.due.isNotEmpty)
                                    _meta('VENCE', 'Dia ${card.due}', muted),
                                  if (card.expiry.isNotEmpty)
                                    _meta('VALIDADE', card.expiry, muted),
                                  const Spacer(),
                                  if (card.selected)
                                    Container(
                                      width: 24,
                                      height: 24,
                                      decoration: const BoxDecoration(
                                        color: InkTone.lime,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Center(
                                        child: Mark(
                                          Symbols.check,
                                          color: InkTone.forest,
                                          size: 14,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _meta(String label, String value, Color labelColor) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        label,
        style: Type.small.copyWith(
          fontSize: TypeSize.mini,
          color: labelColor,
          fontWeight: Weight.bold,
          letterSpacing: .5,
        ),
      ),
      Text(
        value,
        style: Type.small
            .merge(Type.digits)
            .copyWith(color: InkTone.white, fontWeight: Weight.bold),
      ),
    ],
  );

  Widget _text(String text) => Text(
    text,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: Type.lead.copyWith(color: InkTone.white),
  );
}

class _FacePainter extends CustomPainter {
  final Color color;
  final bool selected;
  const _FacePainter(this.color, this.selected);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(16));
    final path = Path()..addRRect(rrect);
    canvas.drawPath(
      path.shift(const Offset(0, -4)),
      Paint()
        ..color = InkTone.scrim.withValues(alpha: .28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    final gradient = LinearGradient(
      begin: Alignment.bottomLeft,
      end: Alignment.topRight,
      colors: [
        Color.lerp(color, InkTone.forest, .28)!,
        color,
        Color.lerp(color, InkTone.white, .16)!,
      ],
      stops: const [0, .55, 1],
    );
    canvas.drawPath(path, Paint()..shader = gradient.createShader(rect));
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = selected ? Lines.strong : Lines.thin
        ..color = selected
            ? InkTone.lime
            : InkTone.white.withValues(alpha: .2),
    );
  }

  @override
  bool shouldRepaint(_FacePainter old) =>
      old.color != color || old.selected != selected;
}
