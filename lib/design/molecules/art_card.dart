import 'dart:ui';

import 'package:flutter/material.dart';

import '../foundation.dart';
import 'content.dart';

/// Card editorial com imagem no fundo, título em caixa alta branco, pílula translúcida e seta verde-lima.
class PhotoCard extends StatelessWidget {
  final String image;
  final String title;
  final String description;
  final String? eyebrow;
  final VoidCallback onTap;
  final double height;

  const PhotoCard({
    super.key,
    required this.image,
    required this.title,
    required this.description,
    this.eyebrow,
    required this.onTap,
    this.height = 140,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '$title. $description',
    excludeSemantics: true,
    child: Material(
      color: InkTone.forest,
      borderRadius: Corners.panel,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        enableFeedback: false,
        child: SizedBox(
          height: height,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                image,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    const ColoredBox(color: InkTone.forest),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xA60E140B),
                      Color(0x330E140B),
                      Color(0x550E140B),
                    ],
                    stops: [0, .55, 1],
                  ),
                ),
              ),
              Padding(
                padding: Pad.panel,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      spacing: 2,
                      children: [
                        if (eyebrow != null && eyebrow!.isNotEmpty)
                          Text(
                            eyebrow!.toUpperCase(),
                            style: Type.small.copyWith(
                              fontSize: 10,
                              height: 1,
                              letterSpacing: .8,
                              fontWeight: Weight.semibold,
                              color: InkTone.white.withValues(alpha: .88),
                            ),
                          ),
                        Text(
                          title.toUpperCase(),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Type.heading.copyWith(
                            color: InkTone.white,
                            fontWeight: Weight.bold,
                            height: 1.05,
                            letterSpacing: -.3,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Row(
                      spacing: Gap.s,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: Corners.pill,
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: InkTone.white.withValues(alpha: .82),
                                  borderRadius: Corners.pill,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: Gap.l,
                                    vertical: Gap.s,
                                  ),
                                  child: Text(
                                    description,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    textHeightBehavior:
                                        const TextHeightBehavior(
                                          leadingDistribution:
                                              TextLeadingDistribution.even,
                                        ),
                                    style: Type.small.copyWith(
                                      color: InkTone.text,
                                      fontWeight: Weight.medium,
                                      height: 1.15,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Container(
                          width: 40,
                          height: 40,
                          decoration: const BoxDecoration(
                            color: InkTone.lime,
                            shape: BoxShape.circle,
                          ),
                          child: const Center(
                            child: Mark(
                              Symbols.next,
                              color: InkTone.forest,
                              size: 18,
                            ),
                          ),
                        ),
                      ],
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

/// Card tocável limpo sem bordas com ilustração opcional, título e descrição.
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
