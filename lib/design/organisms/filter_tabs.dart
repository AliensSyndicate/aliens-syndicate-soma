import 'package:flutter/material.dart';

import '../foundation.dart';

/// Abas em cápsula estilo Wise: ativa em verde-lima e inativas em verde suave.
class FilterTabs extends StatelessWidget {
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  final bool underline;
  const FilterTabs({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
    this.underline = true,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(Gap.l, Gap.xs, Gap.l, Gap.s),
    child: Row(
      spacing: Gap.s,
      children: [
        for (final (i, label) in labels.indexed)
          Expanded(
            child: Semantics(
              selected: i == index,
              button: true,
              child: TextButton(
                style: TextButton.styleFrom(
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: Gap.s,
                    vertical: Gap.s,
                  ),
                  minimumSize: const Size(0, 38),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  backgroundColor: i == index
                      ? InkTone.lime
                      : context.accentSoft,
                  foregroundColor: InkTone.forest,
                  overlayColor: InkTone.transparent,
                ),
                onPressed: () => onChanged(i),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: Type.body.copyWith(
                      fontWeight: i == index ? Weight.semibold : Weight.medium,
                      color: i == index ? InkTone.forest : context.forest,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
