import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: Paddings.sectionHeader,
        child: Row(
          children: <Widget>[
            Expanded(child: Text(text.toUpperCase(), style: TextStyles.sectionHeader)),
            ?trailing,
          ],
        ),
      );
}
