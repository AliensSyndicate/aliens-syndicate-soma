import 'package:flutter/material.dart';

import '../../../design/ui.dart';
import '../data/catalog.dart';

/// Campo que abre uma lista pesquisável (instituições, bandeiras) em um sheet.
class CatalogField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String asset;
  final String searchHint;
  final bool isRequired;
  final String? hint;
  final Widget? trailing;

  const CatalogField(
    this.label,
    this.controller, {
    super.key,
    required this.asset,
    required this.searchHint,
    this.isRequired = false,
    this.hint,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return FormField<String>(
      key: ValueKey(label),
      initialValue: controller.text,
      validator: (value) =>
          isRequired && (value ?? '').isEmpty ? S.required : null,
      builder: (state) => InkWell(
        enableFeedback: false,
        borderRadius: Corners.field,
        onTap: () async {
          FocusScope.of(context).unfocus();
          final picked = await sheet<String>(
            context,
            title: label,
            barrierColor: InkTone.movementScrim,
            child: _CatalogList(
              asset: asset,
              current: controller.text,
              searchHint: searchHint,
            ),
          );
          if (context.mounted && picked != null) {
            controller.text = picked;
            state.didChange(picked);
          }
        },
        child: LabeledInput(
          label,
          isRequired: isRequired,
          child: InputDecorator(
            decoration: InputDecoration(
              errorText: state.errorText,
              suffixIcon: trailing == null
                  ? const Center(
                      widthFactor: 1,
                      heightFactor: 1,
                      child: InputArrow(),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        trailing!,
                        const InputArrow(),
                        const SizedBox(width: Gap.s),
                      ],
                    ),
            ),
            child: Text(
              controller.text.isEmpty ? (hint ?? '') : controller.text,
              style: controller.text.isEmpty
                  ? Type.input.copyWith(color: Theme.of(context).hintColor)
                  : Type.input,
            ),
          ),
        ),
      ),
    );
  }
}

class _CatalogList extends StatefulWidget {
  final String asset;
  final String current;
  final String searchHint;
  const _CatalogList({
    required this.asset,
    required this.current,
    required this.searchHint,
  });

  @override
  State<_CatalogList> createState() => _CatalogListState();
}

class _CatalogListState extends State<_CatalogList> {
  final search = TextEditingController();
  late final future = loadCatalog(widget.asset);
  String query = '';

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<CatalogItem>>(
      future: future,
      initialData: catalogReady(widget.asset),
      builder: (context, snap) {
        if (snap.hasError) return AppText(S.error);
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final all = snap.data!;
        final matches = query.isEmpty
            ? [
                for (final i in all)
                  if (i.popular) i,
              ]
            : [
                for (final i in all)
                  if (i.search.contains(query)) i,
              ];
        return stack([
          SearchField(
            hint: widget.searchHint,
            controller: search,
            onChanged: (v) => setState(() => query = foldText(v.trim())),
          ),
          if (matches.isEmpty)
            const EmptyState()
          else
            Wrap(
              spacing: Gap.s,
              runSpacing: Gap.s,
              children: [
                for (final item in matches)
                  Pill(
                    item.label,
                    selected: item.label == widget.current,
                    onPressed: () => Navigator.pop(context, item.label),
                  ),
              ],
            ),
        ]);
      },
    );
  }
}
