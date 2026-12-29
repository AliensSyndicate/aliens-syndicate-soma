import 'package:flutter/material.dart';

import '../foundation.dart';
import 'content.dart';

/// Card tocável com moldura tracejada estilo Wise, ilustração, título e descrição.
class ArtCard extends StatelessWidget {
  final Widget art;
  final String title, description;
  final VoidCallback onTap;
  const ArtCard({
    super.key,
    required this.art,
    required this.title,
    required this.description,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: DashedCard(
      onTap: onTap,
      padding: Pad.panel,
      child: Row(
        spacing: Gap.l,
        children: [
          art,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: Gap.xs,
              children: [
                Text(title, style: Type.lead.copyWith(color: context.ink)),
                Text(
                  description,
                  style: Type.body.copyWith(color: context.secondary),
                ),
              ],
            ),
          ),
          Mark(Symbols.next, color: context.secondary),
        ],
      ),
    ),
  );
}
