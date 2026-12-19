import 'package:flutter/material.dart';

import '../foundation.dart';
import '../templates/sheet.dart';

class ChoiceField<T extends Object> extends StatelessWidget {
  final String label;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;
  final Map<T, Glyph>? icons;
  final Color barrierColor;
  final bool isRequired;

  /// Agrupa as opções no sheet. A chave é o título do grupo; vazia significa
  /// sem título. Sem `sections`, todas as opções ficam em um único grupo.
  final Map<String, List<T>>? sections;

  /// Mostra o ícone da opção selecionada também no campo fechado.
  final bool iconInField;

  const ChoiceField(
    this.label,
    this.value,
    this.options,
    this.onChanged, {
    super.key,
    this.icons,
    this.sections,
    this.iconInField = true,
    this.isRequired = false,
    this.barrierColor = InkTone.scrim,
  });

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    if (options.length == 2) {
      return Semantics(
        label: label,
        child: LabeledInput(
          label,
          isRequired: isRequired,
          child: Wrap(
            spacing: Gap.s,
            runSpacing: Gap.xs,
            children: [
              for (final option in options.entries)
                Semantics(
                  selected: option.key == value,
                  child: TextButton(
                    style: TextButton.styleFrom(
                      padding: Pad.page,
                      foregroundColor: option.key == value
                          ? InkTone.canvas
                          : context.ink,
                      backgroundColor: option.key == value
                          ? accent
                          : context.surface,
                      overlayColor: InkTone.transparent,
                      textStyle: Type.lead,
                    ),
                    onPressed: () => onChanged(option.key),
                    child: Text(option.value),
                  ),
                ),
            ],
          ),
        ),
      );
    }
    return InkWell(
      enableFeedback: false,
      borderRadius: Corners.field,
      onTap: () async {
        FocusScope.of(context).unfocus();
        final selected = await sheet<T>(
          context,
          title: label,
          barrierColor: barrierColor,
          size: options.length > Dim.fitOptions
              ? SheetSize.full
              : SheetSize.fit,
          child: Builder(
            builder: (sheetContext) {
              Widget pill(T key) {
                final selectedKey = key == value;
                return Semantics(
                  selected: selectedKey,
                  child: TextButton(
                    style: TextButton.styleFrom(
                      shape: const StadiumBorder(),
                      padding: Pad.page,
                      side: selectedKey
                          ? null
                          : const BorderSide(
                              color: InkTone.border,
                              width: Lines.field,
                            ),
                      foregroundColor: selectedKey
                          ? InkTone.canvas
                          : context.ink,
                      backgroundColor: selectedKey ? accent : context.surface,
                      overlayColor: InkTone.transparent,
                      textStyle: Type.lead,
                    ),
                    onPressed: () => Navigator.pop(sheetContext, key),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: Gap.s,
                      children: [
                        if (icons?[key] != null)
                          Mark(
                            icons![key]!,
                            color: selectedKey
                                ? InkTone.canvas
                                : InkTone.inputArrow,
                          ),
                        Text(options[key] ?? ''),
                      ],
                    ),
                  ),
                );
              }

              final groups = sections ?? {'': options.keys.toList()};
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: Gap.l,
                children: [
                  for (final group in groups.entries)
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: Gap.s,
                      children: [
                        if (group.key.isNotEmpty)
                          Text(
                            group.key,
                            style: Type.body.copyWith(color: context.secondary),
                          ),
                        Wrap(
                          spacing: Gap.s,
                          runSpacing: Gap.s,
                          children: [for (final key in group.value) pill(key)],
                        ),
                      ],
                    ),
                ],
              );
            },
          ),
        );
        if (context.mounted && selected != null && selected != value) {
          onChanged(selected);
        }
      },
      child: LabeledInput(
        label,
        isRequired: isRequired,
        child: InputDecorator(
          decoration: const InputDecoration(
            suffixIcon: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: InputArrow(),
            ),
          ),
          child: Row(
            spacing: Gap.s,
            children: [
              if (iconInField && icons?[value] != null)
                Mark(icons![value]!, color: InkTone.inputArrow),
              Expanded(child: Text(options[value] ?? '', style: Type.input)),
            ],
          ),
        ),
      ),
    );
  }
}
