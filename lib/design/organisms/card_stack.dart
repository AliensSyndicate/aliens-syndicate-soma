import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../foundation.dart';
import 'card_preview.dart';

typedef StackedCard = ({
  String title,
  String amount,
  String brand,
  VoidCallback onTap,
  bool selected,
});

/// Cartões empilhados como em uma carteira: cada um cobre a base do anterior.
class CardStack extends StatelessWidget {
  final List<StackedCard> cards;
  const CardStack(this.cards, {super.key});

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    // Faixa visível de cada cartão e o quanto ele segue por baixo do próximo.
    final step = scaler.scale(86), tail = scaler.scale(32);
    return SizedBox(
      height: step * cards.length + tail,
      child: Stack(
        children: [
          for (final (i, card) in cards.indexed)
            Positioned(
              top: step * i,
              left: 0,
              right: 0,
              height: step + tail,
              child: _Face(card, step),
            ),
        ],
      ),
    );
  }
}

class _Face extends StatelessWidget {
  final StackedCard card;
  final double step;
  const _Face(this.card, this.step);

  @override
  Widget build(BuildContext context) {
    final logo = brandLogo(card.brand);
    return Semantics(
      button: true,
      selected: card.selected,
      // A face inteira inclina, para o texto seguir o mesmo ângulo do cartão.
      child: Transform(
        alignment: Alignment.topCenter,
        transform: Matrix4.identity()
          ..setEntry(3, 2, .001)
          ..rotateX(.3),
        child: GestureDetector(
          onTap: card.onTap,
          child: CustomPaint(
            painter: _FacePainter(brandColor(card.brand), card.selected),
            child: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                height: step,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Gap.l),
                  child: Row(
                    spacing: Gap.m,
                    children: [
                      SizedBox(
                        width: 44,
                        height: 28,
                        child: logo == null
                            ? FittedBox(
                                fit: BoxFit.scaleDown,
                                child: _text(card.brand),
                              )
                            : SvgPicture.asset('assets/brands/$logo.svg'),
                      ),
                      Expanded(child: _text(card.title)),
                      if (card.amount.isNotEmpty) _text(card.amount),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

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
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(16)),
      );
    // Sombra para cima, sobre o cartão de trás.
    canvas.drawPath(
      path.shift(const Offset(0, -4)),
      Paint()
        ..color = InkTone.scrim
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawPath(path, Paint()..color = color);
    // Fio claro: separa dois cartões seguidos da mesma bandeira.
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = selected ? Lines.field : Lines.thin
        ..color = selected
            ? InkTone.lime
            : InkTone.white.withValues(alpha: .18),
    );
  }

  @override
  bool shouldRepaint(_FacePainter old) =>
      old.color != color || old.selected != selected;
}
