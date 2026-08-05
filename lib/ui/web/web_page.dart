import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/links.dart';
import '../../core/palette.dart';
import '../widgets/common.dart';
import '../widgets/sky_backdrop.dart';

/// In-app browser for the Privacy Policy and Support pages.
///
/// The rest of the app is fully offline, so this screen has to fail politely
/// when there is no connection instead of showing a browser error page.
class WebPage extends StatefulWidget {
  const WebPage({super.key, required this.title, required this.url});

  final String title;
  final String url;

  @override
  State<WebPage> createState() => _WebPageState();
}

class _WebPageState extends State<WebPage> {
  late final WebViewController _controller;
  int _progress = 0;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Palette.skyHaze)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (int value) => setState(() => _progress = value),
          onPageStarted: (_) => setState(() {
            _failed = false;
            _progress = 0;
          }),
          onPageFinished: (_) => setState(() => _progress = 100),
          onWebResourceError: (WebResourceError error) {
            if (error.isForMainFrame ?? true) {
              setState(() => _failed = true);
            }
          },
        ),
      );
    _load();
  }

  void _load() {
    setState(() {
      _failed = false;
      _progress = 0;
    });
    _controller.loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Palette.skyHaze,
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: Colors.white.withValues(alpha: 0.7),
        bottom: _progress < 100 && !_failed
            ? PreferredSize(
                preferredSize: const Size.fromHeight(3),
                child: LinearProgressIndicator(
                  value: _progress / 100,
                  minHeight: 3,
                  backgroundColor: Colors.transparent,
                  valueColor: const AlwaysStoppedAnimation<Color>(Palette.gold),
                ),
              )
            : null,
      ),
      body: _failed
          ? _OfflineNotice(onRetry: _load)
          : WebViewWidget(controller: _controller),
    );
  }
}

class _OfflineNotice extends StatelessWidget {
  const _OfflineNotice({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        const Positioned.fill(child: SkyBackdrop()),
        Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: EmptyState(
              icon: Icons.cloud_off_rounded,
              title: 'This page needs a connection',
              message:
                  'Cloudspire Charge itself works completely offline, but our '
                  'policy and support pages live on the web. Reconnect and try '
                  'again, or write to ${Links.supportEmail}.',
              action: OlympusButton(
                label: 'Try again',
                icon: Icons.refresh_rounded,
                onPressed: onRetry,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
