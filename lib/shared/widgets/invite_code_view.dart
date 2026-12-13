import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import '../../domain/circles/invite_code.dart';

/// Shows a circle invite code as two groups of letter boxes.
class InviteCodeView extends StatelessWidget {
  const InviteCodeView({super.key, required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    final String c = InviteCode.normalize(code);
    Widget cell(String ch) => Container(
          width: Widths.inviteCodeCell,
          height: Heights.inviteCodeCell,
          margin: const EdgeInsets.symmetric(horizontal: Spacings.xxxs),
          decoration: const BoxDecoration(color: BackgroundColors.brandSoft, borderRadius: Radii.card),
          alignment: Alignment.center,
          child: Text(ch, style: TextStyles.inviteCode.copyWith(color: TextColors.brand)),
        );
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        for (int i = 0; i < c.length; i++) ...<Widget>[
          if (i == InviteCode.length ~/ 2)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: Spacings.xs),
              child: Text('-', style: TextStyles.inviteCode),
            ),
          cell(c[i]),
        ],
      ],
    );
  }
}
