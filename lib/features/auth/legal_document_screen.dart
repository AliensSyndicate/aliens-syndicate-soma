import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/design/tokens.dart';
import '../../core/l10n/l10n.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/feedback_views.dart';
import '../../shared/widgets/loading_indicator.dart';

abstract final class LegalUrls {
  static const String terms =
      'https://aliens-syndicate-docs.web.app/apps/bruci/terms';
  static const String privacy =
      'https://aliens-syndicate-docs.web.app/apps/bruci/policy';
}

class LegalDocumentScreen extends StatefulWidget {
  const LegalDocumentScreen({
    super.key,
    required this.title,
    required this.url,
  });

  final String title;
  final String url;

  @override
  State<LegalDocumentScreen> createState() => _LegalDocumentScreenState();
}

class _LegalDocumentScreenState extends State<LegalDocumentScreen> {
  WebViewController? _controller;
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _initController();
  }

  void _initController() {
    try {
      final WebViewController controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(BackgroundColors.screen)
        ..setNavigationDelegate(
          NavigationDelegate(
            onPageStarted: (_) {
              if (!mounted) return;
              setState(() {
                _loading = true;
                _failed = false;
              });
            },
            onPageFinished: (_) {
              if (!mounted) return;
              setState(() => _loading = false);
            },
            onWebResourceError: (WebResourceError error) {
              if (!mounted || error.isForMainFrame != true) return;
              setState(() {
                _loading = false;
                _failed = true;
              });
            },
          ),
        )
        ..loadRequest(Uri.parse(widget.url));
      _controller = controller;
    } on Object {
      _loading = false;
      _failed = true;
    }
  }

  void _reload() {
    setState(() {
      _loading = true;
      _failed = false;
    });
    if (_controller == null) {
      _initController();
      return;
    }
    _controller!.loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return Scaffold(
      backgroundColor: BackgroundColors.screen,
      appBar: AppTopBar(title: widget.title),
      body: Stack(
        children: <Widget>[
          if (_failed)
            Center(
              child: Padding(
                padding: Paddings.screenAll,
                child: ErrorMessage(
                  message: l10n.errorNetwork,
                  onRetry: _reload,
                ),
              ),
            )
          else if (_controller != null)
            WebViewWidget(controller: _controller!),
          if (_loading)
            const ColoredBox(
              color: BackgroundColors.screen,
              child: Center(child: LoadingIndicator()),
            ),
        ],
      ),
    );
  }
}
