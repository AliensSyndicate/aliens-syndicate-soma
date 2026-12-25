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

/// Moldura de botão do projeto: borda cinza, base mais grossa e cantos arredondados.
BoxDecoration _boxFrame() => BoxDecoration(
  borderRadius: Corners.field,
  border: const Border(
    top: BorderSide(color: InkTone.border, width: Lines.thin),
    left: BorderSide(color: InkTone.border, width: Lines.thin),
    right: BorderSide(color: InkTone.border, width: Lines.thin),
    bottom: BorderSide(color: InkTone.border, width: Gap.xs),
  ),
);

/// Botão quadrado só com o ícone, com a moldura do anexar. [tone] colore o ícone quando ativo.
Widget squareAction(
  String tooltip,
  Glyph glyph,
  VoidCallback? onTap, {
  Color Function(BuildContext context)? tone,
}) => Builder(
  builder: (context) {
    final accent = onTap == null
        ? InkTone.border
        : tone?.call(context) ?? context.secondary;
    return Tooltip(
      message: tooltip,
      child: DecoratedBox(
        decoration: _boxFrame(),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: Corners.field,
            onTap: onTap,
            child: SizedBox.square(
              dimension: Dim.stepper,
              child: Center(
                child: Mark(glyph, color: accent, size: TypeSize.lead),
              ),
            ),
          ),
        ),
      ),
    );
  },
);

/// Dá a todos os ícones de um cabeçalho a mesma cor do botão de fechar.
Widget toned(Color color, List<Widget> actions) => IconButtonTheme(
  data: IconButtonThemeData(
    style: IconButton.styleFrom(
      foregroundColor: color,
      disabledForegroundColor: InkTone.border,
    ),
  ),
  child: Row(mainAxisSize: MainAxisSize.min, children: actions),
);

/// Ocupa o lugar de um botão de ícone enquanto a ação está em andamento.
Widget busyAction(String tooltip) => Tooltip(
  message: tooltip,
  child: const SizedBox.square(
    dimension: Dim.tap,
    child: Center(
      child: SizedBox.square(
        dimension: Dim.icon,
        child: CircularProgressIndicator(
          strokeWidth: Lines.field,
          color: InkTone.text,
        ),
      ),
    ),
  ),
);

/// Botão principal só com ícone, do tamanho de um botão de toque.
Widget sendAction(String tooltip, VoidCallback? onTap) => Builder(
  builder: (context) {
    final accent = Theme.of(context).colorScheme.primary;
    final enabled = onTap != null;
    final button = DecoratedBox(
      decoration: BoxDecoration(
        color: enabled
            ? Color.alphaBlend(InkTone.buttonShade, accent)
            : InkTone.panel,
        borderRadius: Corners.field,
      ),
      child: Padding(
        padding: Pad.buttonEdge,
        child: FilledButton(
          onPressed: onTap,
          style: FilledButton.styleFrom(
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            padding: EdgeInsets.zero,
            backgroundColor: accent,
            disabledBackgroundColor: InkTone.border,
            disabledForegroundColor: InkTone.muted,
            shape: RoundedRectangleBorder(borderRadius: Corners.field),
          ),
          child: Mark(
            Symbols.cart,
            color: enabled ? InkTone.canvas : InkTone.muted,
          ),
        ),
      ),
    );
    // O campo invisível dá ao botão a mesma altura dos campos vizinhos.
    return Tooltip(
      message: tooltip,
      child: SizedBox(
        width: Dim.tap,
        child: Stack(
          children: [
            const Visibility(
              visible: false,
              maintainSize: true,
              maintainAnimation: true,
              maintainState: true,
              child: InputDecorator(
                decoration: InputDecoration(),
                child: Text('', style: Type.input),
              ),
            ),
            Positioned.fill(child: button),
          ],
        ),
      ),
    );
  },
);
Widget textAction({
  required VoidCallback? onPressed,
  required String title,
  bool destructive = false,
}) => TextButton(
  onPressed: onPressed,
  child: destructive ? ErrorLabel(title) : Text(title),
);

/// Botão de fechar de telas e sheets, com o mesmo ícone e cor em todo o app.
Widget closeAction({required VoidCallback? onPressed, String? tooltip}) =>
    IconButton(
      tooltip: tooltip ?? S.close,
      onPressed: onPressed,
      icon: const Mark(Symbols.close, color: InkTone.border),
    );

/// Ação em texto com o tamanho do título do cabeçalho, na cor primária.
Widget captionAction({
  required VoidCallback? onPressed,
  required String title,
}) => TextButton(
  onPressed: onPressed,
  child: Text(
    title.toUpperCase(),
    style: TextStyle(fontSize: TypeSize.body, fontWeight: FontWeight.w800),
  ),
);

/// Botão quadrado, do tamanho dos de ícone, com um texto curto no lugar do ícone.
Widget letterAction(String tooltip, String text, VoidCallback? onTap) =>
    IconButton(
      tooltip: tooltip,
      onPressed: onTap,
      icon: Text(text, style: Type.lead),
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
    decoration: _boxFrame(),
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

/// Abas só de ícones numa cápsula, como o seletor de modo dos apps de entrega.
class IconTabs extends StatelessWidget {
  final List<Glyph> icons;
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelect;
  const IconTabs({
    super.key,
    required this.icons,
    required this.labels,
    required this.selected,
    required this.onSelect,
  }) : assert(icons.length == labels.length);

  @override
  Widget build(BuildContext context) => Material(
    color: context.surface,
    shape: const StadiumBorder(),
    child: SizedBox(
      width: Dim.tabWidth * icons.length,
      height: Dim.nav,
      child: Stack(
        children: [
          AnimatedPositioned(
            duration: Motion.slide,
            curve: Curves.easeOutCubic,
            left: Dim.tabWidth * selected,
            width: Dim.tabWidth,
            height: Dim.nav,
            child: const DecoratedBox(
              decoration: ShapeDecoration(
                shape: StadiumBorder(),
                color: InkTone.blueSoft,
              ),
            ),
          ),
          Row(
            children: [
              for (final (i, icon) in icons.indexed)
                Semantics(
                  selected: i == selected,
                  button: true,
                  label: labels[i],
                  child: Tooltip(
                    message: labels[i],
                    excludeFromSemantics: true,
                    child: InkWell(
                      enableFeedback: false,
                      customBorder: const StadiumBorder(),
                      onTap: () => onSelect(i),
                      child: SizedBox(
                        width: Dim.tabWidth,
                        height: Dim.nav,
                        child: Center(
                          child: TweenAnimationBuilder<Color?>(
                            duration: Motion.slide,
                            tween: ColorTween(
                              end: i == selected
                                  ? InkTone.canvas
                                  : context.secondary,
                            ),
                            builder: (_, color, _) => Mark(icon, color: color),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}
