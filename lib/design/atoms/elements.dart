import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../tokens/tokens.dart';

class Mark extends StatelessWidget {
  final Glyph glyph;
  final Color? color;
  final double size;
  const Mark(this.glyph, {super.key, this.color, this.size = Dim.icon});
  @override
  Widget build(BuildContext context) => HugeIcon(
    icon: glyph,
    color: color ?? IconTheme.of(context).color ?? context.ink,
    size: size,
    strokeWidth: Lines.icon,
  );
}

/// Ícone circular com borda fina e badge opcional, no estilo Wise.
class IconCircle extends StatelessWidget {
  final Glyph glyph;
  final Color? color;
  final Color? background;
  final Color? borderColor;
  final double size;
  final double iconSize;
  final Widget? badge;
  const IconCircle(
    this.glyph, {
    super.key,
    this.color,
    this.background,
    this.borderColor,
    this.size = Dim.avatar,
    this.iconSize = Dim.icon,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final circle = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background ?? context.base,
        shape: BoxShape.circle,
        border: Border.all(
          color: borderColor ?? context.elementSecondary,
          width: Lines.thin,
        ),
      ),
      child: Center(
        child: Mark(glyph, color: color ?? context.ink, size: iconSize),
      ),
    );
    if (badge == null) return circle;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        circle,
        Positioned(right: -2, bottom: -2, child: badge!),
      ],
    );
  }
}

/// Avatar circular preenchido pela cor da categoria, com ícone contrastante.
class CategoryAvatar extends StatelessWidget {
  final Glyph glyph;
  final String category;
  final Widget? badge;
  const CategoryAvatar({
    super.key,
    required this.glyph,
    required this.category,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final bg = category.isNotEmpty
        ? categoryColor(category)
        : context.surfaceAlt;
    final fg = ThemeData.estimateBrightnessForColor(bg) == Brightness.light
        ? InkTone.forest
        : InkTone.white;
    final circle = Container(
      width: Dim.avatar,
      height: Dim.avatar,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Center(child: Mark(glyph, color: fg, size: Dim.avatarIcon)),
    );
    if (badge == null) return circle;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        circle,
        Positioned(right: -2, bottom: -2, child: badge!),
      ],
    );
  }
}

/// Badge circular pequeno (ex.: + verde-lima ou ! amarelo) sobre ícones.
class IconBadge extends StatelessWidget {
  final Glyph glyph;
  final Color color;
  final Color iconColor;
  const IconBadge(
    this.glyph, {
    super.key,
    this.color = InkTone.lime,
    this.iconColor = InkTone.forest,
  });

  @override
  Widget build(BuildContext context) => Container(
    width: 18,
    height: 18,
    decoration: BoxDecoration(
      color: color,
      shape: BoxShape.circle,
      border: Border.all(color: context.base, width: 1.5),
    ),
    child: Center(child: Mark(glyph, color: iconColor, size: 11)),
  );
}

Widget action(String label, Glyph glyph, VoidCallback? onTap) =>
    IconButton(tooltip: label, onPressed: onTap, icon: Mark(glyph));
Widget label(BuildContext context, String value) =>
    Text(value, style: Type.body.copyWith(color: context.secondary));
Widget digits(String value, {TextStyle style = Type.lead, Color? color}) =>
    Align(
      alignment: Alignment.centerLeft,
      widthFactor: 1,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          value,
          style: style.merge(Type.digits).copyWith(color: color),
        ),
      ),
    );

class ErrorLabel extends StatelessWidget {
  final String text;
  const ErrorLabel(this.text, {super.key});
  @override
  Widget build(BuildContext context) =>
      Text(text, style: Type.error(context.error));
}

class StatusMark extends StatelessWidget {
  final bool round;
  final Color color;
  const StatusMark({super.key, required this.round, required this.color});
  @override
  Widget build(BuildContext context) => Container(
    width: Dim.mark,
    height: Dim.mark,
    decoration: BoxDecoration(
      color: color,
      shape: round ? BoxShape.circle : BoxShape.rectangle,
    ),
  );
}

class AppText extends StatelessWidget {
  final String value;
  final TextStyle style;
  final TextAlign? textAlign;
  final bool muted;
  const AppText(
    this.value, {
    super.key,
    this.style = Type.body,
    this.textAlign,
    this.muted = false,
  });
  @override
  Widget build(BuildContext context) => Text(
    value,
    style: muted ? style.copyWith(color: context.secondary) : style,
    textAlign: textAlign,
  );
}

class LoadingIndicator extends StatelessWidget {
  final bool linear;
  const LoadingIndicator({super.key, this.linear = false});
  @override
  Widget build(BuildContext context) => linear
      ? LinearProgressIndicator(
          minHeight: Dim.chart,
          borderRadius: Corners.pill,
        )
      : const CircularProgressIndicator();
}

class LabeledInput extends StatelessWidget {
  final String label;
  final Widget child;
  final bool isRequired;
  const LabeledInput(
    this.label, {
    super.key,
    required this.child,
    this.isRequired = false,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: Gap.xs,
    children: [
      ExcludeSemantics(
        child: AppText(
          isRequired ? '$label *' : label,
          style: Type.body.copyWith(
            fontWeight: Weight.medium,
            color: context.ink,
          ),
        ),
      ),
      Semantics(
        label: isRequired ? '$label, ${S.required}' : label,
        child: child,
      ),
    ],
  );
}

class InputArrow extends StatelessWidget {
  const InputArrow({super.key});
  @override
  Widget build(BuildContext context) =>
      Mark(Symbols.down, size: Dim.inputArrow, color: context.secondary);
}
