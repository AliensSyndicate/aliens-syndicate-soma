import 'package:flutter/material.dart';

import '../foundation.dart';
import '../molecules/controls.dart';

Future<T?> sheet<T>(BuildContext context, Widget content) =>
    showModalBottomSheet<T>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: Dim.rail),
      builder: (context) => SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: SingleChildScrollView(padding: Pad.panel, child: content),
        ),
      ),
    );
Widget stack(String title, List<Widget> children) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  mainAxisSize: MainAxisSize.min,
  spacing: Gap.m,
  children: [
    Text(title, style: Type.heading),
    ...children,
  ],
);
Future<bool> confirm(BuildContext context, String prompt) => showDialog<bool>(
  context: context,
  builder: (c) => AlertDialog(
    title: Text(prompt, style: Type.lead),
    actions: [
      textAction(onPressed: () => Navigator.pop(c, false), title: S.cancel),
      primary(S.confirm, () => Navigator.pop(c, true)),
    ],
  ),
).then((v) => v ?? false);
