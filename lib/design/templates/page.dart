import 'package:flutter/material.dart';

import '../foundation.dart';
import '../molecules/tab_motion.dart';
import '../organisms/navigation.dart';

class PageFrame extends StatelessWidget {
  final Widget header, child;
  final TabBarMenu? navigation;
  final Widget? footer, topSection;
  final List<Widget> alerts;
  final bool scrollable, bleed;
  final Key? pageKey;
  const PageFrame({
    super.key,
    required this.header,
    this.navigation,
    this.footer,
    this.topSection,
    required this.child,
    this.alerts = const [],
    this.scrollable = true,
    this.bleed = false,
    this.pageKey,
  });
  @override
  Widget build(BuildContext context) {
    final menu = navigation ?? MenuScope.of(context);
    return Scaffold(
      bottomNavigationBar: menu,
      body: TabMotion.enter(
        context,
        Column(
          children: [
            ?topSection,
            Expanded(
              child: SafeArea(
                top: topSection == null,
                bottom: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: Dim.rail),
                    child: Column(
                      children: [
                        header,
                        ...alerts,
                        Expanded(
                          child: Builder(
                            builder: (bodyContext) => bleed
                                ? child
                                : scrollable
                                ? ListView(
                                    key: pageKey,
                                    padding: Pad.page.copyWith(
                                      bottom:
                                          Pad.page.bottom +
                                          (footer == null
                                              ? MediaQuery.paddingOf(
                                                  bodyContext,
                                                ).bottom
                                              : 0),
                                    ),
                                    children: [child],
                                  )
                                : SafeArea(
                                    top: false,
                                    left: false,
                                    right: false,
                                    child: Padding(
                                      padding: Pad.page,
                                      child: child,
                                    ),
                                  ),
                          ),
                        ),
                        if (footer != null)
                          SafeArea(
                            top: false,
                            child: Padding(padding: Pad.page, child: footer),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Cabeçalho que some ao descer a lista e volta ao subir, acompanhando o dedo.
class CollapsingPage extends StatefulWidget {
  final Widget header, child;
  const CollapsingPage({super.key, required this.header, required this.child});
  @override
  State<CollapsingPage> createState() => _CollapsingPageState();
}

class _CollapsingPageState extends State<CollapsingPage>
    with SingleTickerProviderStateMixin {
  // 1 = cabeçalho inteiro à mostra, 0 = escondido.
  late final reveal = AnimationController(
    vsync: this,
    value: 1,
    duration: Motion.slide,
  );
  final headerKey = GlobalKey();
  double extent = Dim.entriesHeader;
  bool revealing = false;

  @override
  void dispose() {
    reveal.dispose();
    super.dispose();
  }

  // Mede a altura real do cabeçalho, que cresce com o texto ampliado.
  void measure() {
    final height = headerKey.currentContext?.size?.height;
    if (mounted && height != null && height != extent) {
      setState(() => extent = height);
    }
  }

  bool collapse(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    if (n is ScrollUpdateNotification && n.scrollDelta != null) {
      final delta = n.scrollDelta!;
      if (n.metrics.pixels <= 0) {
        reveal.value = 1;
      } else if (!n.metrics.outOfRange && delta != 0) {
        revealing = delta < 0;
        reveal.value = (reveal.value - delta / extent).clamp(0.0, 1.0);
      }
    } else if (n is ScrollEndNotification && reveal.value % 1 != 0) {
      reveal.animateTo(revealing ? 1 : 0, curve: Curves.easeOutCubic);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => measure());
    return Stack(
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: collapse,
          child: ListView(
            padding: Pad.page.copyWith(
              top: extent,
              bottom: Pad.page.bottom + MediaQuery.paddingOf(context).bottom,
            ),
            children: [widget.child],
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: AnimatedBuilder(
            animation: reveal,
            builder: (context, child) => Opacity(
              opacity: reveal.value,
              child: Transform.translate(
                offset: Offset(0, -(1 - reveal.value) * extent),
                child: child,
              ),
            ),
            child: ColoredBox(
              color: Theme.of(context).scaffoldBackgroundColor,
              child: Padding(
                key: headerKey,
                padding: Pad.page,
                child: widget.header,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Páginas que acompanham o dedo na tela inteira, como o TabBarView do Material.
/// Cada página rola sozinha; [index] muda por arrasto ou por código.
class SwipePages extends StatefulWidget {
  final int index;
  final ValueChanged<int> onChanged;
  final Widget Function(BuildContext context, int index) builder;
  final int count;
  final double topInset;
  final ScrollPhysics? physics;
  const SwipePages({
    super.key,
    required this.index,
    required this.count,
    required this.onChanged,
    required this.builder,
    this.topInset = 0,
    this.physics,
  });
  @override
  State<SwipePages> createState() => _SwipePagesState();
}

class _SwipePagesState extends State<SwipePages> {
  late final controller = PageController(initialPage: widget.index);
  int? target;

  @override
  void didUpdateWidget(SwipePages old) {
    super.didUpdateWidget(old);
    if (old.index == widget.index || !controller.hasClients) return;
    if (target == null && controller.page?.round() == widget.index) return;
    final index = widget.index;
    target = index;
    controller
        .animateToPage(
          widget.index,
          duration: Motion.slide,
          curve: Curves.easeOutCubic,
        )
        .whenComplete(() {
          if (mounted && target == index) target = null;
        });
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollEndNotification>(
        onNotification: (event) {
          if (event.depth == 0 && event.metrics.axis == Axis.horizontal) {
            // Um toque pode interromper a animação em uma aba intermediária.
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted ||
                  !controller.hasClients ||
                  target != null ||
                  controller.position.isScrollingNotifier.value) {
                return;
              }
              final page = controller.page?.round();
              if (page != null && page != widget.index) widget.onChanged(page);
            });
          }
          return false;
        },
        child: PageView.builder(
          physics: widget.physics,
          controller: controller,
          itemCount: widget.count,
          onPageChanged: (i) {
            if (target == null) widget.onChanged(i);
          },
          itemBuilder: (context, i) {
            final padding = Pad.page.copyWith(
              top: widget.topInset > 0 ? widget.topInset : Pad.page.top,
              bottom: Pad.page.bottom + MediaQuery.paddingOf(context).bottom,
            );
            // A altura depende da janela, não da posição de rolagem.
            return LayoutBuilder(
              builder: (context, constraints) => CustomScrollView(
                key: PageStorageKey(i),
                slivers: [
                  SliverPadding(
                    padding: padding,
                    sliver: SliverToBoxAdapter(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: (constraints.maxHeight - padding.vertical)
                              .clamp(0.0, double.infinity),
                        ),
                        child: widget.builder(context, i),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );
}
