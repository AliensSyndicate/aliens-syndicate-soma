import 'package:flutter/material.dart';

import '../foundation.dart';
import '../molecules/controls.dart';
import '../molecules/empty_state.dart';
import '../molecules/pill.dart';
import '../molecules/search_field.dart';
import '../../features/finance/data/catalog.dart' show foldText;
import '../templates/sheet.dart';

/// Botões lado a lado, usados nas abas do Novo lançamento e de Lançamentos.
class OptionButtons<T extends Object> extends StatelessWidget {
  final Map<T, String> options;
  final T value;
  final ValueChanged<T> onChanged;

  /// Sem a área de toque extra do Material, para a altura ser a do botão visível.
  final bool snug;
  const OptionButtons(
    this.options,
    this.value,
    this.onChanged, {
    super.key,
    this.snug = false,
  });

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Wrap(
      spacing: Gap.s,
      runSpacing: Gap.xs,
      children: [
        for (final option in options.entries)
          Semantics(
            selected: option.key == value,
            child: TextButton(
              style: TextButton.styleFrom(
                tapTargetSize: snug ? MaterialTapTargetSize.shrinkWrap : null,
                padding: Pad.page,
                foregroundColor: option.key == value
                    ? InkTone.canvas
                    : context.ink,
                backgroundColor: option.key == value ? accent : context.surface,
                overlayColor: InkTone.transparent,
                textStyle: Type.lead,
              ),
              onPressed: () => onChanged(option.key),
              child: Text(option.value),
            ),
          ),
      ],
    );
  }
}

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

  final bool iconInField;

  /// Com texto, o sheet ganha um campo fixo no topo que filtra as opções.
  final String? searchHint;

  /// Mostra as opções como pílulas em vez de linhas.
  final bool pills;

  /// Substitui as opções por este texto enquanto só existe a opção vazia.
  final String? emptyText;

  /// Com este callback, o cabeçalho do sheet ganha o botão Criar.
  final VoidCallback? onCreate;

  /// Desenha as opções filtradas no lugar das linhas e pílulas.
  final Widget Function(List<T> keys, ValueChanged<T> pick)? builder;

  const ChoiceField(
    this.label,
    this.value,
    this.options,
    this.onChanged, {
    super.key,
    this.icons,
    this.sections,
    this.iconInField = true,
    this.searchHint,
    this.pills = false,
    this.emptyText,
    this.isRequired = false,
    this.onCreate,
    this.builder,
    this.barrierColor = InkTone.scrim,
  });

  @override
  Widget build(BuildContext context) {
    if (options.length == 2 && onCreate == null) {
      return Semantics(
        label: label,
        child: LabeledInput(
          label,
          isRequired: isRequired,
          child: OptionButtons<T>(options, value, onChanged),
        ),
      );
    }
    return InkWell(
      enableFeedback: false,
      borderRadius: Corners.field,
      onTap: () => open(context),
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

  Future<void> open(BuildContext context) async {
    final accent = Theme.of(context).colorScheme.primary;

    FocusScope.of(context).unfocus();
    var creating = false;
    final query = ValueNotifier('');
    final selected = await sheet<T>(
      context,
      title: label,
      barrierColor: barrierColor,
      action: onCreate == null
          ? null
          : Builder(
              builder: (sheetContext) => captionAction(
                title: S.create,
                onPressed: () {
                  creating = true;
                  Navigator.pop(sheetContext);
                },
              ),
            ),
      // Sem nada cadastrado não há o que buscar.
      top: searchHint == null || (emptyText != null && options.length == 1)
          ? null
          : SearchField(
              hint: searchHint!,
              onChanged: (v) => query.value = foldText(v.trim()),
            ),
      child: ValueListenableBuilder(
        valueListenable: query,
        builder: (sheetContext, text, _) {
          // Linha da lista: borda grossa embaixo, como nas bandeiras de referência.
          Widget row(T key) {
            final selectedKey = key == value;
            final line = selectedKey ? accent : InkTone.border;
            return Semantics(
              selected: selectedKey,
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  enableFeedback: false,
                  borderRadius: Corners.card,
                  onTap: () => Navigator.pop(sheetContext, key),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: selectedKey
                          ? accent.withValues(alpha: .12)
                          : context.surface,
                      borderRadius: Corners.card,
                      border: Border(
                        top: BorderSide(color: line, width: Lines.field),
                        left: BorderSide(color: line, width: Lines.field),
                        right: BorderSide(color: line, width: Lines.field),
                        bottom: BorderSide(color: line, width: 4),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Gap.l,
                        vertical: Gap.m,
                      ),
                      child: Row(
                        spacing: Gap.m,
                        children: [
                          if (icons?[key] != null)
                            Mark(
                              icons![key]!,
                              color: selectedKey ? accent : InkTone.inputArrow,
                            ),
                          Expanded(
                            child: Text(
                              options[key] ?? '',
                              style: Type.lead.copyWith(color: context.ink),
                            ),
                          ),
                          AnimatedContainer(
                            duration: Motion.slide,
                            width: 24,
                            height: 24,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: selectedKey ? accent : null,
                              border: selectedKey
                                  ? null
                                  : Border.all(
                                      color: context.elementSecondary,
                                      width: Lines.field,
                                    ),
                            ),
                            child: selectedKey
                                ? const Mark(
                                    Symbols.check,
                                    color: InkTone.canvas,
                                    size: 16,
                                  )
                                : null,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          }

          final all = sections ?? {'': options.keys.toList()};
          if (emptyText != null && options.length == 1) {
            return SizedBox(
              width: double.infinity,
              child: EmptyState(message: emptyText!),
            );
          }

          final groups = {
            for (final group in all.entries)
              group.key: [
                for (final key in group.value)
                  if (foldText(options[key] ?? '').contains(text)) key,
              ],
          }..removeWhere((_, keys) => keys.isEmpty);
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: Gap.l,
            children: [
              if (groups.isEmpty) const EmptyState(),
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
                    if (builder != null)
                      builder!(
                        group.value,
                        (key) => Navigator.pop(sheetContext, key),
                      )
                    else if (pills)
                      Wrap(
                        spacing: Gap.s,
                        runSpacing: Gap.s,
                        children: [
                          for (final key in group.value)
                            Pill(
                              options[key] ?? '',
                              icon: icons?[key],
                              selected: key == value,
                              onPressed: () => Navigator.pop(sheetContext, key),
                            ),
                        ],
                      )
                    else
                      Column(
                        spacing: Gap.s,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [for (final key in group.value) row(key)],
                      ),
                  ],
                ),
            ],
          );
        },
      ),
    );
    if (!context.mounted) return;
    if (creating) {
      onCreate?.call();
    } else if (selected != null && selected != value) {
      onChanged(selected);
    }
  }
}
