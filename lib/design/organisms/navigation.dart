import 'package:flutter/material.dart';

import '../foundation.dart';

class TabBarMenu extends StatelessWidget {
  final List<String> labels;
  final List<Glyph> icons;
  final int tab;
  final ValueChanged<int> onSelect;
  const TabBarMenu({
    super.key,
    required this.labels,
    required this.icons,
    required this.tab,
    required this.onSelect,
  }) : assert(labels.length == icons.length);
  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).scaffoldBackgroundColor,
    child: SafeArea(
      top: false,
      child: Padding(
        padding: Pad.tile,
        child: Row(
          children: [
            for (final e in labels.indexed)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: e.$1 == tab,
                  label: e.$2,
                  child: InkWell(
                    onTap: () => onSelect(e.$1),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      spacing: Gap.xs,
                      children: [
                        Container(
                          width: Dim.tap,
                          height: Dim.indicatorHeight,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            borderRadius: Corners.pill,
                            color: tab == e.$1 ? InkTone.lime : null,
                          ),
                          child: Mark(
                            icons[e.$1],
                            color: tab == e.$1
                                ? InkTone.black
                                : context.secondary,
                          ),
                        ),
                        ExcludeSemantics(
                          child: Text(
                            e.$2,
                            style: Type.small.copyWith(
                              color: tab == e.$1
                                  ? context.ink
                                  : context.secondary,
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
