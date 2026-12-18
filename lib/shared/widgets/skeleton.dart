import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import 'map_markers.dart';

/// Pulsa os blocos [SkeletonBox] / [SkeletonCircle] de [child] enquanto o
/// conteúdo real carrega. Com animações desativadas no aparelho, fica parado.
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, required this.child});

  final Widget child;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final Animation<double> _opacity = Tween<double>(
    begin: 0.45,
    end: 1,
  ).animate(CurvedAnimation(parent: _pulse, curve: Curves.easeInOut));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _pulse.stop();
      _pulse.value = 1;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: FadeTransition(opacity: _opacity, child: widget.child),
  );
}

/// Bloco retangular cinza (linha de texto, imagem, botão).
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.radius = Spacings.xs,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: BackgroundColors.disabled,
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}

/// Bloco circular cinza (avatar).
class SkeletonCircle extends StatelessWidget {
  const SkeletonCircle({super.key, this.size = Sizes.avatarMd});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: const BoxDecoration(
      color: BackgroundColors.disabled,
      shape: BoxShape.circle,
    ),
  );
}

/// Linha de lista: avatar, duas linhas de texto e, opcionalmente, um botão.
class SkeletonListTile extends StatelessWidget {
  const SkeletonListTile({
    super.key,
    this.titleWidth = 140,
    this.subtitleWidth = 96,
    this.trailing,
  });

  final double titleWidth;
  final double subtitleWidth;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: Heights.listTile),
    padding: Paddings.listTile,
    child: Row(
      children: <Widget>[
        const SkeletonCircle(),
        const SizedBox(width: Spacings.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              SkeletonBox(width: titleWidth, height: 14),
              const SizedBox(height: Spacings.xs),
              SkeletonBox(width: subtitleWidth, height: 12),
            ],
          ),
        ),
        if (trailing != null) ...<Widget>[
          const SizedBox(width: Spacings.md),
          trailing!,
        ],
      ],
    ),
  );
}

/// Lista de linhas-esqueleto com larguras variadas para parecer natural.
class SkeletonList extends StatelessWidget {
  const SkeletonList({
    super.key,
    this.count = 6,
    this.trailing,
    this.padding = EdgeInsets.zero,
  });

  static const List<double> _titleWidths = <double>[150, 120, 170, 130, 160];
  static const List<double> _subtitleWidths = <double>[90, 110, 80, 100, 120];

  final int count;

  /// Mostrado à direita de cada linha (botão de ação, horário).
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Skeleton(
    // ListView sem rolagem: corta o excesso em telas baixas e funciona tanto
    // em área limitada quanto dentro de outra lista.
    child: ListView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: padding,
      children: <Widget>[
        for (int i = 0; i < count; i++)
          SkeletonListTile(
            key: ValueKey<String>('skeleton-row-$i'),
            titleWidth: _titleWidths[i % _titleWidths.length],
            subtitleWidth: _subtitleWidths[i % _subtitleWidths.length],
            trailing: trailing,
          ),
      ],
    ),
  );
}

/// Grade de quadrados com nome e contagem, como a tela de Grupos.
class SkeletonGrid extends StatelessWidget {
  const SkeletonGrid({
    super.key,
    this.count = 6,
    this.padding = EdgeInsets.zero,
  });

  final int count;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Skeleton(
    child: GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: padding,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: Spacings.lg,
        mainAxisSpacing: Spacings.xl,
        childAspectRatio: 0.78,
      ),
      itemCount: count,
      itemBuilder: (BuildContext context, int i) => Column(
        key: ValueKey<String>('skeleton-cell-$i'),
        children: <Widget>[
          const AspectRatio(
            aspectRatio: 1,
            child: SkeletonBox(height: double.infinity, radius: Radii.lg),
          ),
          const SizedBox(height: Spacings.sm),
          const SkeletonBox(width: 88, height: 14),
          const SizedBox(height: Spacings.xs),
          const SkeletonBox(width: 56, height: 12),
        ],
      ),
    ),
  );
}
