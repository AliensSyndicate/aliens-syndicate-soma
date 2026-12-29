import 'package:flutter/material.dart';

import '../foundation.dart';

Widget primary(
  String title,
  VoidCallback? onTap, {
  Glyph? glyph,
  bool accent = false,
}) => Builder(
  builder: (context) {
    final bg = accent ? context.forest : InkTone.lime;
    final fg = accent ? InkTone.white : InkTone.forest;
    return FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: fg,
        overlayColor: InkTone.transparent,
        shape: const StadiumBorder(),
      ),
      onPressed: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: Gap.s,
        children: [
          if (glyph != null) Mark(glyph, color: fg),
          Flexible(child: Text(title)),
        ],
      ),
    );
  },
);

BoxDecoration _boxFrame(BuildContext context) => BoxDecoration(
  color: context.surface,
  borderRadius: Corners.pill,
  border: Border.all(color: context.elementSecondary, width: Lines.thin),
);

/// Botão quadrado só com o ícone. [tone] colore o ícone quando ativo.
Widget squareAction(
  String tooltip,
  Glyph glyph,
  VoidCallback? onTap, {
  Color Function(BuildContext context)? tone,
}) => Builder(
  builder: (context) {
    final accent = onTap == null
        ? context.elementSecondary
        : tone?.call(context) ?? context.forest;
    return Tooltip(
      message: tooltip,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.surfaceAlt,
          shape: BoxShape.circle,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: const CircleBorder(),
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
Widget toned(Color color, List<Widget> actions) => Builder(
  builder: (context) => IconButtonTheme(
    data: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: color,
        disabledForegroundColor: context.elementSecondary,
      ),
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: actions),
  ),
);

/// Ocupa o lugar de um botão de ícone enquanto a ação está em andamento.
Widget busyAction(String tooltip) => Builder(
  builder: (context) => Tooltip(
    message: tooltip,
    child: SizedBox.square(
      dimension: Dim.tap,
      child: Center(
        child: SizedBox.square(
          dimension: Dim.icon,
          child: CircularProgressIndicator(
            strokeWidth: Lines.strong,
            color: context.forest,
          ),
        ),
      ),
    ),
  ),
);

/// Botão principal só com ícone, do tamanho de um botão de toque.
Widget sendAction(String tooltip, VoidCallback? onTap) => Builder(
  builder: (context) {
    final enabled = onTap != null;
    final button = FilledButton(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: EdgeInsets.zero,
        backgroundColor: InkTone.lime,
        overlayColor: InkTone.transparent,
        disabledBackgroundColor: context.elementSecondary,
        disabledForegroundColor: context.secondary,
        shape: const StadiumBorder(),
      ),
      child: Mark(
        Symbols.cart,
        color: enabled ? InkTone.forest : context.secondary,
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

/// Botão circular neutro para fechar telas e sheets, no estilo Wise.
Widget closeAction({required VoidCallback? onPressed, String? tooltip}) =>
    Builder(
      builder: (context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: Gap.xs),
        child: IconButton(
          tooltip: tooltip ?? S.close,
          onPressed: onPressed,
          style: IconButton.styleFrom(
            backgroundColor: context.surfaceAlt,
            foregroundColor: context.forest,
            minimumSize: const Size.square(Dim.avatar),
            fixedSize: const Size.square(Dim.avatar),
            shape: const CircleBorder(),
            padding: EdgeInsets.zero,
          ),
          icon: Mark(Symbols.close, color: context.forest, size: 20),
        ),
      ),
    );

/// Ação em cápsula verde-suave no cabeçalho (estilo "Abrir uma conta" da Wise).
Widget captionAction({
  required VoidCallback? onPressed,
  required String title,
}) => Builder(
  builder: (context) => TextButton(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      backgroundColor: InkTone.lime,
      foregroundColor: InkTone.forest,
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: Gap.l, vertical: Gap.s),
      minimumSize: const Size(0, 38),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
    child: Text(
      title,
      style: const TextStyle(
        fontSize: TypeSize.body,
        fontWeight: Weight.semibold,
      ),
    ),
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
}) => Builder(
  builder: (context) => Align(
    alignment: Alignment.centerLeft,
    child: DecoratedBox(
      decoration: _boxFrame(context),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: Corners.pill,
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
) => Builder(
  builder: (context) => Wrap(
    spacing: Gap.xs,
    runSpacing: Gap.xs,
    children: [
      for (final (index, glyph) in icons.indexed)
        IconButton(
          isSelected: index == selected,
          style: IconButton.styleFrom(
            backgroundColor: index == selected
                ? InkTone.lime
                : context.surface,
            shape: const CircleBorder(),
          ),
          onPressed: () => onSelect(index),
          tooltip: '${S.icon} ${index + 1}',
          icon: Mark(
            glyph,
            color: index == selected ? InkTone.forest : context.ink,
          ),
        ),
    ],
  ),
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
    title: AppText(widget.title, style: Type.lead),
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
        backgroundColor: InkTone.lime,
        padding: Pad.none,
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      icon: const Mark(Symbols.add, color: InkTone.forest),
    ),
  );
}

class SaveButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final String label;
  const SaveButton({super.key, required this.onPressed, this.label = S.save});

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      minimumSize: const Size(double.infinity, Dim.tap),
      backgroundColor: InkTone.lime,
      foregroundColor: InkTone.forest,
      overlayColor: InkTone.transparent,
      disabledBackgroundColor: context.elementSecondary,
      disabledForegroundColor: context.secondary,
      shape: const StadiumBorder(),
      textStyle: Type.lead,
      elevation: 0,
    ),
    child: Text(label),
  );
}

/// Abas só de ícones numa cápsula.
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
                color: InkTone.lime,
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
                                  ? InkTone.forest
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
