import 'package:flutter/material.dart';

import '../tokens/tokens.dart';

class PageFrame extends StatelessWidget {
  final Widget header, navigation, child;
  final List<Widget> alerts;
  final bool scrollable;
  final Key? pageKey;
  const PageFrame({
    super.key,
    required this.header,
    required this.navigation,
    required this.child,
    this.alerts = const [],
    this.scrollable = true,
    this.pageKey,
  });
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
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
                                  MediaQuery.paddingOf(bodyContext).bottom,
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
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: navigation,
    );
  }
}
