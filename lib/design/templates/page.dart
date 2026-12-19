import 'package:flutter/material.dart';

import '../tokens/tokens.dart';

class PageFrame extends StatelessWidget {
  final Widget header, child;
  final Widget? navigation, footer;
  final List<Widget> alerts;
  final bool scrollable;
  final Key? pageKey;
  const PageFrame({
    super.key,
    required this.header,
    this.navigation,
    this.footer,
    required this.child,
    this.alerts = const [],
    this.scrollable = true,
    this.pageKey,
  });
  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
                    builder: (bodyContext) => scrollable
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
      bottomNavigationBar: navigation,
    );
  }
}
