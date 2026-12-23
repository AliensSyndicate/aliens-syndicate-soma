import 'package:flutter/material.dart';

import '../ui.dart';

/// Card tocável com ilustração à esquerda, título e descrição.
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
    child: Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: Corners.card,
        side: BorderSide(color: context.elementSecondary, width: Lines.field),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        enableFeedback: false,
        child: Padding(
          padding: Pad.panel,
          child: Row(
            spacing: Gap.xl,
            children: [
              art,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: Gap.s,
                  children: [
                    Text(title, style: Type.lead),
                    Text(
                      description,
                      style: Type.body.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
