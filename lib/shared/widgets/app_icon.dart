import 'package:flutter/widgets.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../core/design/tokens.dart';

/// The only widget that draws interface icons (Hugeicons).
class AppIcon extends StatelessWidget {
  const AppIcon(this.icon, {super.key, this.size = IconSizes.md, this.color = TextColors.primary});

  final AppIconData icon;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      HugeIcon(icon: icon, size: size, color: color, strokeWidth: IconSizes.strokeWidth);
}
