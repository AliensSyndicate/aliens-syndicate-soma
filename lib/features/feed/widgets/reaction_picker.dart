import 'package:flutter/material.dart';

import '../../../core/design/tokens.dart';
import '../../../shared/widgets/glass_surface.dart';
import '../check_in_feed_item.dart';

/// Builds the floating reaction picker shown above [anchorKey]'s widget, or
/// null when the anchor is not laid out. The caller inserts the entry into the
/// [Overlay] and removes it in [onClose].
///
/// Shared by the check-in card and the Rastro viewer so both pick reactions
/// the same way.
OverlayEntry? buildReactionPickerEntry(
  BuildContext context, {
  required GlobalKey anchorKey,
  required String itemId,
  required CheckInReaction? selected,
  required VoidCallback onClose,
  required ValueChanged<CheckInReaction?> onSelect,
}) {
  final RenderBox? button =
      anchorKey.currentContext?.findRenderObject() as RenderBox?;
  if (button == null || !button.hasSize) return null;
  final Size screen = MediaQuery.sizeOf(context);
  final Offset buttonPos = button.localToGlobal(Offset.zero);
  const double pickerWidth = 264;
  const double pickerHeight = 48;
  final double left = (buttonPos.dx + button.size.width / 2 - pickerWidth / 2)
      .clamp(Spacings.lg, screen.width - pickerWidth - Spacings.lg);
  final double top = (buttonPos.dy - pickerHeight - Spacings.sm).clamp(
    MediaQuery.paddingOf(context).top + Spacings.sm,
    screen.height - pickerHeight - Spacings.lg,
  );

  return OverlayEntry(
    builder: (BuildContext context) => Stack(
      children: <Widget>[
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: onClose,
          ),
        ),
        Positioned(
          left: left,
          top: top,
          width: pickerWidth,
          height: pickerHeight,
          child: Material(
            type: MaterialType.transparency,
            child: GlassSurface(
              key: ValueKey<String>('reaction-picker-$itemId'),
              borderRadius: Radii.chip,
              color: Glass.sheetTint,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: <Widget>[
                  for (final CheckInReaction reaction in CheckInReaction.values)
                    _ReactionOption(
                      key: ValueKey<String>(
                        'reaction-option-$itemId-${reaction.name}',
                      ),
                      reaction: reaction,
                      selected: selected == reaction,
                      onTap: () => onSelect(selected == reaction ? null : reaction),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _ReactionOption extends StatelessWidget {
  const _ReactionOption({
    super.key,
    required this.reaction,
    required this.selected,
    required this.onTap,
  });

  final CheckInReaction reaction;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: selected ? Glass.selected : Colors.transparent,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(reaction.emoji, style: const TextStyle(fontSize: 22)),
    ),
  );
}
