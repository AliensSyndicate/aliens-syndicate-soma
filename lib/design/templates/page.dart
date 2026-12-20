import 'package:flutter/material.dart';

import '../tokens/tokens.dart';

class PageFrame extends StatelessWidget {
  final Widget header, child;
  final Widget? navigation, footer;
  final List<Widget> alerts;
  final bool scrollable, bleed;
  final Key? pageKey;
  const PageFrame({
    super.key,
    required this.header,
    this.navigation,
    this.footer,
    required this.child,
    this.alerts = const [],
    this.scrollable = true,
    this.bleed = false,
    this.pageKey,
  });
  @override
  Widget build(BuildContext context) {
    final scaffold = Scaffold(
      extendBody: navigation != null,
      body: SafeArea(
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
                                      ? MediaQuery.paddingOf(bodyContext).bottom
                                      : 0),
                            ),
                            children: [child],
                          )
                        : SafeArea(
                            top: false,
                            left: false,
                            right: false,
                            child: Padding(padding: Pad.page, child: child),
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
      bottomNavigationBar: navigation == null
          ? null
          : const SafeArea(
              top: false,
              child: SizedBox(height: Dim.menuButton + 2 * Gap.l),
            ),
    );
    if (navigation == null) return scaffold;
    return Stack(fit: StackFit.expand, children: [scaffold, navigation!]);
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
  const SwipePages({
    super.key,
    required this.index,
    required this.count,
    required this.onChanged,
    required this.builder,
    this.topInset = 0,
  });
  @override
  State<SwipePages> createState() => _SwipePagesState();
}

class _SwipePagesState extends State<SwipePages> {
  late final controller = PageController(initialPage: widget.index);
  bool animating = false;

  @override
  void didUpdateWidget(SwipePages old) {
    super.didUpdateWidget(old);
    final page = controller.page?.round();
    if (page == null || page == widget.index) return;
    animating = true;
    controller
        .animateToPage(
          widget.index,
          duration: Motion.slide,
          curve: Curves.easeOutCubic,
        )
        .whenComplete(() => animating = false);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageView.builder(
    controller: controller,
    itemCount: widget.count,
    onPageChanged: (i) {
      if (!animating) widget.onChanged(i);
    },
    itemBuilder: (context, i) => CustomScrollView(
      slivers: [
        SliverPadding(
          padding: Pad.page.copyWith(
            top: widget.topInset > 0 ? widget.topInset : Pad.page.top,
            bottom: Pad.page.bottom + MediaQuery.paddingOf(context).bottom,
          ),
          sliver: SliverToBoxAdapter(child: widget.builder(context, i)),
        ),
      ],
    ),
  );
}
