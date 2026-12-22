import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../foundation.dart';

class EmptyState extends StatelessWidget {
  final Widget? action;
  final String message;
  const EmptyState({super.key, this.action, this.message = S.emptyState});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: Pad.panel,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: Gap.l,
        children: [
          SvgPicture.asset(
            'assets/design/empty.svg',
            width: Dim.emptyArt,
            excludeFromSemantics: true,
          ),
          Text(
            message,
            style: Type.body.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          ?action,
        ],
      ),
    ),
  );
}

/// Mantém os controles no topo e centraliza o estado vazio na área restante.
/// Em telas pequenas, o conteúdo inteiro pode rolar.
class ResultsView extends StatelessWidget {
  final Widget? header, content, action;
  const ResultsView({super.key, this.header, this.content, this.action});

  @override
  Widget build(BuildContext context) => CustomScrollView(
    slivers: [
      if (header != null) SliverToBoxAdapter(child: header),
      if (content != null)
        SliverToBoxAdapter(child: content)
      else
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(action: action),
        ),
    ],
  );
}
