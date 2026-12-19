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
    color: color ?? IconTheme.of(context).color ?? InkTone.inputArrow,
    size: size,
    strokeWidth: Lines.icon,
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
      ? const LinearProgressIndicator()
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
        child: AppText(isRequired ? '$label *' : label, style: Type.lead),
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
      const Mark(Symbols.down, size: Dim.inputArrow, color: InkTone.inputArrow);
}
