import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';

class LoadingIndicator extends StatelessWidget {
  const LoadingIndicator({super.key, this.size = Sizes.loader, this.color = AppColors.primary});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: CircularProgressIndicator(strokeWidth: Sizes.loaderStroke, color: color),
      );
}

/// Full-area loading state.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.label});

  final String? label;

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const LoadingIndicator(),
            if (label != null) ...<Widget>[
              const SizedBox(height: Spacings.md),
              Text(label!, style: TextStyles.footnote),
            ],
          ],
        ),
      );
}
