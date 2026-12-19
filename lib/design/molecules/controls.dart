import 'package:flutter/material.dart';

import '../foundation.dart';

Widget primary(String title, VoidCallback? onTap, {Glyph? glyph}) =>
    FilledButton(
      onPressed: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: Gap.s,
        children: [
          if (glyph != null) Mark(glyph, color: InkTone.black),
          Flexible(child: Text(title)),
        ],
      ),
    );
void message(BuildContext context, String text) {
  showMessage(ScaffoldMessenger.of(context), text);
}

Widget textAction({
  required VoidCallback? onPressed,
  required String title,
  bool destructive = false,
}) => TextButton(
  onPressed: onPressed,
  child: destructive ? ErrorLabel(title) : Text(title),
);
Widget outlineAction({
  required VoidCallback? onPressed,
  required String title,
}) => OutlinedButton(onPressed: onPressed, child: Text(title));
Widget itemTile({
  Widget? leading,
  required Widget title,
  Widget? subtitle,
  Widget? trailing,
  VoidCallback? onTap,
  bool flush = false,
}) => ListTile(
  contentPadding: flush ? Pad.none : null,
  leading: leading,
  title: title,
  subtitle: subtitle,
  trailing: trailing,
  onTap: onTap,
);
Widget toggleTile({
  required String title,
  required bool value,
  required ValueChanged<bool> onChanged,
}) => SwitchListTile(
  contentPadding: Pad.none,
  title: Text(title),
  value: value,
  onChanged: onChanged,
);
Widget glyphPicker(
  List<Glyph> icons,
  int selected,
  ValueChanged<int> onSelect,
) => Wrap(
  children: [
    for (final (index, glyph) in icons.indexed)
      IconButton(
        isSelected: index == selected,
        style: IconButton.styleFrom(
          backgroundColor: index == selected ? InkTone.lime : null,
        ),
        onPressed: () => onSelect(index),
        tooltip: '${S.icon} ${index + 1}',
        icon: Mark(glyph, color: index == selected ? InkTone.black : null),
      ),
  ],
);

class ExpandableSection extends StatefulWidget {
  final String title;
  final bool initiallyExpanded;
  final List<Widget> children;
  const ExpandableSection({
    super.key,
    required this.title,
    required this.initiallyExpanded,
    required this.children,
  });
  @override
  State<ExpandableSection> createState() => _ExpandableSectionState();
}

class _ExpandableSectionState extends State<ExpandableSection> {
  late bool expanded = widget.initiallyExpanded;
  @override
  Widget build(BuildContext context) => ExpansionTile(
    title: AppText(widget.title),
    tilePadding: Pad.none,
    initiallyExpanded: widget.initiallyExpanded,
    onExpansionChanged: (value) => setState(() => expanded = value),
    trailing: AnimatedRotation(
      turns: expanded ? 0.5 : 0,
      duration: Motion.quick,
      child: const Mark(Symbols.down),
    ),
    children: widget.children,
  );
}

void showMessage(
  ScaffoldMessengerState messenger,
  String text, {
  VoidCallback? undo,
}) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        duration: undo == null ? Motion.message : Motion.undo,
        action: undo == null
            ? null
            : SnackBarAction(label: S.undo, onPressed: undo),
      ),
    );
}
