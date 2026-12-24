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
                Text(title, style: Type.heading),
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
  final Widget? trailing;
  const CloseHeader(this.title, {super.key, this.trailing});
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

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: S.settings,
    onPressed: onPressed,
    padding: EdgeInsets.zero,
    alignment: Alignment.centerLeft,
    // Sem a folga do alvo de toque, o avatar alinha com o texto.
    style: const ButtonStyle(tapTargetSize: MaterialTapTargetSize.shrinkWrap),
    icon: name.isEmpty
        ? const Mark(Symbols.settings)
        // Moldura como a do botão secundário: base mais grossa que o resto.
        : DecoratedBox(
            decoration: const ShapeDecoration(
              color: InkTone.white,
              shape: StadiumBorder(),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                Lines.field,
                Lines.field,
                Lines.field,
                Gap.xs,
              ),
              child: CircleAvatar(
                radius: Dim.avatarRadius,
                foregroundImage: photo == null ? null : NetworkImage(photo!),
                child: Text(name.characters.first.toUpperCase()),
              ),
            ),
          ),
  );
}

/// Faixa do topo, no tom do menu principal: barra de status e avatar.
class AvatarBar extends StatelessWidget {
  final Widget avatar;
  final String name;
  const AvatarBar(this.avatar, {super.key, required this.name});

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light.copyWith(
      statusBarColor: InkTone.transparent,
    ),
    child: ColoredBox(
      // O menu é o painel a 60% sobre o fundo.
      color: Color.alphaBlend(
        context.surface.withValues(alpha: 0.6),
        InkTone.canvas,
      ),
      child: SafeArea(
        bottom: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Dim.rail),
            child: Padding(
              padding: Pad.page.copyWith(top: Gap.xxl, bottom: Gap.xxl),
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
