import 'package:flutter/material.dart';

import '../foundation.dart';
import '../molecules/content.dart';
import '../molecules/controls.dart';
import '../molecules/empty_state.dart';
import '../molecules/pill.dart';
import '../molecules/search_field.dart';
import '../../features/finance/data/catalog.dart' show foldText;
import '../templates/sheet.dart';

/// Botões em cápsula lado a lado no estilo Wise.
class OptionButtons<T extends Object> extends StatelessWidget {
  final Map<T, String> options;
  final T value;
  final ValueChanged<T> onChanged;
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
    return Wrap(
      spacing: Gap.s,
      runSpacing: Gap.xs,
      children: [
        for (final option in options.entries)
          Semantics(
            selected: option.key == value,
            child: TextButton(
              style: TextButton.styleFrom(
                shape: const StadiumBorder(),
                tapTargetSize: snug ? MaterialTapTargetSize.shrinkWrap : null,
                padding: const EdgeInsets.symmetric(
                  horizontal: Gap.l,
                  vertical: Gap.s,
                ),
                foregroundColor: option.key == value
                    ? InkTone.forest
                    : context.forest,
                backgroundColor: option.key == value
                    ? InkTone.lime
                    : context.accentSoft,
                overlayColor: InkTone.transparent,
                textStyle: Type.body.copyWith(fontWeight: Weight.bold),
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
  final Map<String, List<T>>? sections;
  final bool iconInField;
  final String? searchHint;
  final bool pills;
  final String? emptyText;
  final VoidCallback? onCreate;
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
                Mark(icons![value]!, color: context.secondary),
              Expanded(child: Text(options[value] ?? '', style: Type.input)),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> open(BuildContext context) async {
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
      top: searchHint == null || (emptyText != null && options.length == 1)
          ? null
          : SearchField(
              hint: searchHint!,
              onChanged: (v) => query.value = foldText(v.trim()),
            ),
      child: ValueListenableBuilder(
        valueListenable: query,
        builder: (sheetContext, text, _) {
          Widget row(T key) {
            final selectedKey = key == value;
            return Semantics(
              selected: selectedKey,
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  enableFeedback: false,
                  borderRadius: Corners.card,
                  onTap: () => Navigator.pop(sheetContext, key),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Gap.xs,
                      vertical: Gap.m,
                    ),
                    child: Row(
                      spacing: Gap.m,
                      children: [
                        if (icons?[key] != null)
                          IconCircle(
                            icons![key]!,
                            color: selectedKey
                                ? context.forest
                                : context.ink,
                            background: selectedKey
                                ? context.accentSoft
                                : context.base,
                          ),
                        Expanded(
                          child: Text(
                            options[key] ?? '',
                            style: Type.lead.copyWith(color: context.ink),
                          ),
                        ),
                        RadioCircle(selected: selectedKey),
                      ],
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
              if (groups.isEmpty)
                const SizedBox(width: double.infinity, child: EmptyState()),
              for (final group in groups.entries)
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: Gap.s,
                  children: [
                    if (group.key.isNotEmpty)
                      Text(
                        group.key,
                        style: Type.body.copyWith(
                          color: context.secondary,
                          fontWeight: Weight.medium,
                        ),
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
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final key in group.value) row(key),
                        ],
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
