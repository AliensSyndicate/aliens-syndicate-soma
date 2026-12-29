import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../foundation.dart';

/// Proporção do cartão ID-1 (85,60 × 53,98 mm), em 4 px por mm.
const _size = Size(342.4, 215.92);

// Começo do nome no catálogo e o arquivo do logo.
const _logos = {
  'visa': 'visa',
  'master': 'mastercard',
  'elo': 'elo',
  'american express': 'amex',
  'hiper': 'hipercard',
  'diners': 'diners',
  'discover': 'discover',
};

/// Arquivo do logo em assets/brands, quando a bandeira tem um.
String? brandLogo(String brand) {
  final name = brand.toLowerCase();
  return _logos.entries.where((e) => name.startsWith(e.key)).firstOrNull?.value;
}

/// Cor padrão da bandeira; verde-lima Wise para cartões sem bandeira mapeada.
Color brandColor(String brand) => switch (brandLogo(brand)) {
  'visa' => const Color(0xFF1434CB),
  'mastercard' => const Color(0xFF1D2420),
  'elo' => const Color(0xFF0E0F0C),
  'amex' => const Color(0xFF006566),
  'hipercard' => const Color(0xFFB3131B),
  'diners' => const Color(0xFF004A77),
  'discover' => const Color(0xFF2C3D36),
  _ => InkTone.forest,
};

/// Representação do cartão que se preenche com o formulário.
class CardPreview extends StatelessWidget {
  final TextEditingController name, holder, bank, number, expiry, brand, cvv;
  // Final já salvo, para quando o número não pode ser decifrado neste aparelho.
  final String? last;
  const CardPreview({
    super.key,
    required this.name,
    required this.holder,
    required this.bank,
    required this.number,
    required this.expiry,
    required this.brand,
    required this.cvv,
    this.last,
  });

  @override
  Widget build(BuildContext context) => DecoratedBox(
    // Mesma moldura dos campos, fora da escala para não engrossar.
    position: DecorationPosition.foreground,
    decoration: BoxDecoration(
      borderRadius: Corners.card,
      border: Border.all(color: context.elementSecondary, width: Lines.thin),
    ),
    child: MediaQuery.withNoTextScaling(
      child: FittedBox(
        child: ListenableBuilder(
          listenable: Listenable.merge([
            name,
            holder,
            bank,
            number,
            expiry,
            brand,
            cvv,
          ]),
          builder: (context, _) => _plate(),
        ),
      ),
    ),
  );

  Widget _plate() {
    // O código do banco (341 - Itaú) não é impresso no cartão.
    final issuer = bank.text.replaceFirst(RegExp(r'^\d+ - '), '');
    final title = name.text.trim();
    final owner = holder.text.trim();
    final color = brandColor(brand.text);
    return AnimatedContainer(
      duration: Motion.elastic,
      width: _size.width,
      height: _size.height,
      padding: const EdgeInsets.all(Gap.l),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: Corners.card,
        gradient: LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [
            Color.lerp(color, InkTone.forest, .35)!,
            color,
            Color.lerp(color, InkTone.white, .2)!,
          ],
          stops: const [0, .55, 1],
        ),
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(
          color: InkTone.white,
          fontWeight: FontWeight.w700,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              spacing: Gap.s,
              children: [
                Expanded(
                  child: SizedBox(
                    height: 24,
                    child: _Appear(
                      title.isEmpty ? S.nickname : title,
                      size: TypeSize.lead,
                      faded: title.isEmpty,
                    ),
                  ),
                ),
                SizedBox(
                  width: 120,
                  child: SizedBox(
                    height: 24,
                    child: _Appear(
                      issuer.isEmpty ? S.bank : issuer,
                      size: 13,
                      faded: issuer.isEmpty,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(
              height: 26,
              width: double.infinity,
              child: _Characters(
                owner.isEmpty ? S.holderName : owner,
                size: 18,
                spacing: 5,
                weight: FontWeight.w500,
                faded: true,
              ),
            ),
            const Spacer(),
            const SizedBox(height: Gap.xs),
            SizedBox(
              height: 32,
              width: double.infinity,
              child: _Characters(
                _printedNumber(),
                size: 22,
                spacing: 11,
                weight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: Gap.xs),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: Gap.s,
              children: [
                _value('VALIDADE', expiry.text, S.expiryHint),
                _value(S.cvv, cvv.text, '•••'),
                const Spacer(),
                SizedBox(
                  height: 32,
                  width: 100,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: _mark(),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _value(String label, String text, String empty) => SizedBox(
    width: 62,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 9,
            color: InkTone.white.withValues(alpha: .55),
          ),
        ),
        SizedBox(
          height: 20,
          child: _Characters(
            text.isEmpty ? empty : text,
            size: 14,
            faded: text.isEmpty,
          ),
        ),
      ],
    ),
  );

  String _printedNumber() {
    var digits = number.text.replaceAll(' ', '');
    final flag = brand.text.toLowerCase();
    final groups = flag.contains('amex') || flag.contains('american express')
        ? const [4, 6, 5]
        : flag.contains('diners') && digits.length <= 14
        ? const [4, 6, 4]
        : digits.length > 16
        ? const [4, 4, 4, 4, 3]
        : const [4, 4, 4, 4];
    final length = groups.fold(0, (sum, group) => sum + group);
    if (digits.isEmpty && last != null) digits = last!.padLeft(length, '•');
    final filled = digits.padRight(length, '•');
    var start = 0;
    return [for (final group in groups) filled.substring(start, start += group)]
        .join(' ');
  }

  Widget _mark() {
    final text = brand.text.toLowerCase();
    final logo = brandLogo(text);
    return AnimatedSwitcher(
      duration: Motion.elastic,
      switchInCurve: Curves.easeOutBack,
      transitionBuilder: (child, animation) =>
          ScaleTransition(scale: animation, child: child),
      child: logo != null
          ? SizedBox(
              key: ValueKey(('logo', logo)),
              width: 52,
              height: 32,
              child: SvgPicture.asset(
                'assets/brands/$logo.svg',
                alignment: Alignment.centerRight,
              ),
            )
          : ConstrainedBox(
              key: ValueKey(('name', text)),
              constraints: const BoxConstraints(maxWidth: 100),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  text.isEmpty ? S.brand : brand.text.toUpperCase(),
                  style: TextStyle(
                    color: text.isEmpty
                        ? InkTone.white.withValues(alpha: .55)
                        : InkTone.lime,
                    fontSize: TypeSize.lead,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ),
    );
  }
}

/// Texto em que cada caractere sobe ao surgir ou mudar.
class _Characters extends StatelessWidget {
  final String text;
  final double size, spacing;
  final bool faded;
  final FontWeight? weight;
  const _Characters(
    this.text, {
    required this.size,
    this.spacing = 4,
    this.weight,
    this.faded = false,
  });

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, char) in text.characters.indexed)
          char == ' '
              ? SizedBox(width: spacing)
              : _Swap(
                  key: ValueKey(i),
                  child: Text(
                    char,
                    key: ValueKey(char),
                    style: TextStyle(
                      fontSize: size,
                      fontWeight: weight,
                      color: InkTone.white.withValues(
                        alpha: faded || char == '•' ? .55 : 1,
                      ),
                    ),
                  ),
                ),
      ],
    ),
  );
}

class _Appear extends StatelessWidget {
  final String text;
  final double size;
  final bool faded;
  const _Appear(this.text, {required this.size, this.faded = false});

  @override
  Widget build(BuildContext context) => _Swap(
    child: Text(
      text,
      // ValueKey(texto) colidiria com as chaves dos campos do formulário.
      key: ValueKey((_Appear, text)),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: size,
        color: InkTone.white.withValues(alpha: faded ? .55 : 1),
      ),
    ),
  );
}

class _Swap extends StatelessWidget {
  final Widget child;
  const _Swap({super.key, required this.child});

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Motion.slide,
    switchInCurve: Curves.easeOutBack,
    layoutBuilder: (current, previous) => Stack(
      alignment: Alignment.centerLeft,
      children: [...previous, ?current],
    ),
    transitionBuilder: (child, animation) => FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, .6),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    ),
    child: child,
  );
}
