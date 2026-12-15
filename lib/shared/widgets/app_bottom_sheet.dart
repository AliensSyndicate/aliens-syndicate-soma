import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import 'glass_surface.dart';
import 'map_markers.dart';
import 'spring_motion.dart';

class SheetHandle extends StatelessWidget {
  const SheetHandle({super.key});

  @override
  Widget build(BuildContext context) => SizedBox(
    height: Heights.sheetDragHandle,
    width: double.infinity,
    child: Center(
      child: Container(
        width: Widths.sheetHandle,
        height: Heights.sheetHandle,
        decoration: const BoxDecoration(
          color: BorderColors.strong,
          borderRadius: Radii.handle,
        ),
      ),
    ),
  );
}

Future<T?> showAppBottomSheet<T>(
  BuildContext context, {
  String? title,
  required WidgetBuilder builder,
  bool scrollControlled = true,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: scrollControlled,
  backgroundColor: Colors.transparent,
  barrierColor: AppColors.scrim.withValues(alpha: Opacities.scrim),
  shape: const RoundedRectangleBorder(borderRadius: Radii.sheet),
  sheetAnimationStyle: reduceMotion(context)
      ? AnimationStyle.noAnimation
      : AppMotion.sheet,
  builder: (BuildContext ctx) => Padding(
    padding: EdgeInsets.fromLTRB(
      Spacings.lg,
      0,
      Spacings.lg,
      MediaQueryData.fromView(View.of(ctx)).padding.bottom,
    ),
    child: GlassSurface(
      borderRadius: Radii.sheet,
      color: Glass.sheetTint,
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
                child: Text(
                  title,
                  style: TextStyles.title,
                  textAlign: TextAlign.center,
                ),
              ),
            Flexible(child: builder(ctx)),
          ],
        ),
      ),
    ),
  ),
);
