import 'package:flutter/material.dart';

import '../foundation.dart';
import '../molecules/controls.dart';

Widget sectionHeader(String title) => ConstrainedBox(
  constraints: const BoxConstraints(minHeight: Dim.entriesHeader),
  child: Center(heightFactor: 1, child: PageHeader(title: title)),
);

class PageHeader extends StatelessWidget {
  final String title, name;
  final String? photo;
  final VoidCallback? settings;
  final String? subtitle;
  final Widget? trailing;
  // Título maior e afastado da seção de cima.
  final bool large;
  const PageHeader({
    super.key,
    required this.title,
    this.settings,
    this.subtitle,
    this.trailing,
    this.name = '',
    this.photo,
    this.large = false,
  });
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: large ? Pad.hero : Pad.page,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: large ? Type.title : Type.heading),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: Type.small.copyWith(color: context.secondary),
                  ),
              ],
            ),
          ),
          ?trailing,
          if (settings != null)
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
  final String? subtitle;
  const TitleHeader(this.title, {super.key, this.subtitle});
  @override
  Widget build(BuildContext context) => Padding(
    padding: Pad.page,
    child: Align(
      alignment: Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(header: true, child: AppText(title, style: Type.heading)),
          if (subtitle != null)
            AppText(
              subtitle!,
              style: Type.small.copyWith(color: context.secondary),
            ),
        ],
      ),
    ),
  );
}

/// Cabeçalho das telas de cadastro: X para fechar e título ao lado.
class CloseHeader extends StatelessWidget {
  final String title;
  const CloseHeader(this.title, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: Pad.sheetHeader,
    child: Row(
      children: [
        closeAction(onPressed: () => Navigator.pop(context)),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: Type.heading),
          ),
        ),
      ],
    ),
  );
}
