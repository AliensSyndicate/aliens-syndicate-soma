import 'package:flutter/material.dart';

import '../foundation.dart';

import '../molecules/controls.dart';

class PageHeader extends StatelessWidget {
  final String title, name;
  final String? photo;
  final VoidCallback settings;
  final VoidCallback? assistant, add;
  const PageHeader({
    super.key,
    required this.title,
    required this.settings,
    this.name = '',
    this.photo,
    this.assistant,
    this.add,
  });
  @override
  Widget build(BuildContext context) {
    final compact =
        MediaQuery.sizeOf(context).width < Dim.compact ||
        MediaQuery.textScalerOf(context).scale(TypeSize.body) > TypeSize.lead;
    return Padding(
      padding: Pad.page,
      child: Row(
        children: [
          Expanded(child: Text(title, style: Type.heading)),
          if (assistant != null)
            action(S.assistant, Symbols.assistant, assistant),
          IconButton(
            tooltip: S.settings,
            onPressed: settings,
            icon: name.isEmpty
                ? const Mark(Symbols.settings)
                : CircleAvatar(
                    radius: Dim.avatarRadius,
                    foregroundImage: photo == null
                        ? null
                        : NetworkImage(photo!),
                    child: Text(name.characters.first.toUpperCase()),
                  ),
          ),
          if (add != null)
            if (compact)
              IconButton.filled(
                tooltip: S.newEntry,
                style: IconButton.styleFrom(backgroundColor: InkTone.lime),
                onPressed: add,
                icon: const Mark(Symbols.add, color: InkTone.black),
              )
            else
              primary(S.newButton, add, glyph: Symbols.add),
        ],
      ),
    );
  }
}
