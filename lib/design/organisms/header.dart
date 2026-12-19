import 'package:flutter/material.dart';

import '../foundation.dart';

class PageHeader extends StatelessWidget {
  final String title, name;
  final String? photo;
  final VoidCallback settings;
  final VoidCallback? assistant;
  const PageHeader({
    super.key,
    required this.title,
    required this.settings,
    this.name = '',
    this.photo,
    this.assistant,
  });
  @override
  Widget build(BuildContext context) {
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
        ],
      ),
    );
  }
}

class TitleHeader extends StatelessWidget {
  final String title;
  const TitleHeader(this.title, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: Pad.page,
    child: Align(
      alignment: Alignment.centerLeft,
      child: Semantics(
        header: true,
        child: AppText(title, style: Type.heading),
      ),
    ),
  );
}
