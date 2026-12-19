import 'package:flutter/material.dart';

import '../foundation.dart';

Widget primary(
  String title,
  VoidCallback? onTap, {
  Glyph? glyph,
  bool accent = false,
}) => FilledButton(
  style: accent ? FilledButton.styleFrom(backgroundColor: InkTone.lilac) : null,
  onPressed: onTap,
  child: Row(
    mainAxisSize: MainAxisSize.min,
    mainAxisAlignment: MainAxisAlignment.center,
    spacing: Gap.s,
    children: [
      if (glyph != null) Mark(glyph, color: InkTone.canvas),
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
Widget boxAction({
  required VoidCallback? onPressed,
  required String title,
  required Color color,
}) => Align(
  alignment: Alignment.centerLeft,
  child: DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: Corners.field,
      border: const Border(
        top: BorderSide(color: InkTone.border, width: Lines.thin),
        left: BorderSide(color: InkTone.border, width: Lines.thin),
        right: BorderSide(color: InkTone.border, width: Lines.thin),
        bottom: BorderSide(color: InkTone.border, width: Gap.xs),
      ),
    ),
    child: Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: Corners.field,
        onTap: onPressed,
        child: SizedBox(
          height: Dim.tap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Gap.l),
            child: Center(
              child: Text(title, style: Type.lead.copyWith(color: color)),
            ),
          ),
        ),
      ),
    ),
  ),
);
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
          backgroundColor: index == selected ? InkTone.lilac : null,
        ),
        onPressed: () => onSelect(index),
        tooltip: '${S.icon} ${index + 1}',
        icon: Mark(glyph, color: index == selected ? InkTone.canvas : null),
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
    enableFeedback: false,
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
        // Com ação, o Flutter mantém a faixa até alguém dispensar e ignora a duração.
        persist: false,
        action: undo == null
            ? null
            : SnackBarAction(label: S.undo, onPressed: undo),
      ),
    );
}

class CreateButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const CreateButton({super.key, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 1,
    child: IconButton.filled(
      tooltip: label,
      onPressed: onTap,
      style: IconButton.styleFrom(
        shape: const CircleBorder(),
        backgroundColor: InkTone.blue,
        padding: Pad.none,
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      icon: const Mark(Symbols.add, color: InkTone.canvas),
    ),
  );
}

class NavigationItem extends StatelessWidget {
  final Glyph glyph;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const NavigationItem({
    super.key,
    required this.glyph,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    label: label,
    child: Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: InkWell(
        enableFeedback: false,
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox.square(
          dimension: Dim.nav,
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? InkTone.blue : null,
            ),
            child: Mark(
              glyph,
              color: selected ? InkTone.canvas : context.secondary,
            ),
          ),
        ),
      ),
    ),
  );
}

class SaveButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final String label;
  const SaveButton({super.key, required this.onPressed, this.label = S.save});

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final enabled = onPressed != null;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: enabled
            ? Color.alphaBlend(InkTone.buttonShade, accent)
            : InkTone.panel,
        borderRadius: Corners.field,
      ),
      child: Padding(
        padding: Pad.buttonEdge,
        child: FilledButton(
          onPressed: onPressed,
          style: FilledButton.styleFrom(
            minimumSize: const Size(double.infinity, Dim.tap),
            backgroundColor: accent,
            disabledBackgroundColor: InkTone.border,
            disabledForegroundColor: InkTone.muted,
            shape: RoundedRectangleBorder(borderRadius: Corners.field),
          ),
          child: Text(label),
        ),
      ),
    );
  }
}
