import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
  const PageHeader({
    super.key,
    required this.title,
    this.settings,
    this.subtitle,
    this.trailing,
    this.name = '',
    this.photo,
  });
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: Pad.page,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Type.title.copyWith(color: context.ink)),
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
            AvatarButton(name: name, photo: photo, onPressed: settings!),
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
          Semantics(header: true, child: AppText(title, style: Type.title)),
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

/// Cabeçalho das telas internas: botão circular neutro à esquerda e título.
class CloseHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const CloseHeader(this.title, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
    padding: Pad.sheetHeader.copyWith(bottom: Gap.s),
    child: Row(
      children: [
        closeAction(onPressed: () => Navigator.pop(context)),
        const SizedBox(width: Gap.xs),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: Type.heading.copyWith(color: context.ink)),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

class AvatarButton extends StatelessWidget {
  final String name;
  final String? photo;
  final VoidCallback onPressed;
  const AvatarButton({
    super.key,
    required this.name,
    required this.photo,
    required this.onPressed,
  });

  String _initials(String raw) {
    final parts = raw.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '';
    if (parts.length == 1) return parts.first.characters.take(2).toString().toUpperCase();
    return '${parts.first.characters.first}${parts.last.characters.first}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: S.settings,
    onPressed: onPressed,
    padding: EdgeInsets.zero,
    alignment: Alignment.centerLeft,
    style: const ButtonStyle(tapTargetSize: MaterialTapTargetSize.shrinkWrap),
    icon: name.isEmpty
        ? Container(
            width: Dim.avatar,
            height: Dim.avatar,
            decoration: BoxDecoration(
              color: context.surfaceAlt,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Mark(Symbols.settings, color: context.forest, size: 20),
            ),
          )
        : CircleAvatar(
            radius: Dim.avatarRadius,
            backgroundColor: context.surfaceAlt,
            foregroundColor: context.forest,
            foregroundImage: photo == null ? null : NetworkImage(photo!),
            child: Text(
              _initials(name),
              style: Type.body.copyWith(
                fontWeight: Weight.bold,
                color: context.forest,
              ),
            ),
          ),
  );
}

/// Faixa limpa do topo com avatar circular e saudação, no estilo Wise.
class AvatarBar extends StatelessWidget {
  final Widget avatar;
  final String name;
  const AvatarBar(this.avatar, {super.key, required this.name});

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.dark.copyWith(
      statusBarColor: InkTone.transparent,
    ),
    child: ColoredBox(
      color: context.base,
      child: SafeArea(
        bottom: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Dim.rail),
            child: Padding(
              padding: Pad.page.copyWith(top: Gap.m, bottom: Gap.xs),
              child: Row(
                spacing: Gap.m,
                children: [
                  avatar,
                  Expanded(
                    child: Text(
                      name.isEmpty ? S.hello : '${S.hello}, $name',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Type.lead.copyWith(color: context.ink),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
