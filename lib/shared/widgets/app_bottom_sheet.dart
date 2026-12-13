import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import 'glass_surface.dart';

/// Grab handle drawn at the top of sheets.
class SheetHandle extends StatelessWidget {
  const SheetHandle({super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: Paddings.sheetHandle,
        child: Center(
          child: Container(
            width: Widths.sheetHandle,
            height: Heights.sheetHandle,
            decoration: const BoxDecoration(color: BorderColors.strong, borderRadius: Radii.handle),
          ),
        ),
      );
}

/// Modal glass sheet with rounded top corners, a handle and an optional title.
Future<T?> showAppBottomSheet<T>(
  BuildContext context, {
  String? title,
  required WidgetBuilder builder,
  bool scrollControlled = true,
}) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: scrollControlled,
      backgroundColor: Colors.transparent,
      barrierColor: AppColors.scrim.withValues(alpha: Opacities.scrim),
      shape: const RoundedRectangleBorder(borderRadius: Radii.sheetTop),
      builder: (BuildContext ctx) => GlassSurface(
        borderRadius: Radii.sheetTop,
        color: Glass.sheetTint,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const SheetHandle(),
                if (title != null)
                  Padding(
                    padding: Paddings.listTile,
                    child: Text(title, style: TextStyles.title, textAlign: TextAlign.center),
                  ),
                Flexible(child: builder(ctx)),
              ],
            ),
          ),
        ),
      ),
    );
