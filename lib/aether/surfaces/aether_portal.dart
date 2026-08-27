import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import '../keep/bolt_relay.dart';
import '../currents/nimbus_probe.dart';
import '../currents/sky_agent.dart';
import '../keep/spire_vault.dart';
import 'signal_gap_page.dart';

class AetherPortal extends StatefulWidget {
  const AetherPortal({
    super.key,
    required this.url,
    required this.vault,
    required this.probe,
    required this.notifications,
    required this.agent,
    this.coldLaunch = false,
  });

  final String url;
  final SpireVault vault;
  final NimbusProbe probe;
  final BoltRelay notifications;
  final SkyAgent agent;
  final bool coldLaunch;

  @override
  State<AetherPortal> createState() => _AetherPortalState();
}

class _AetherPortalState extends State<AetherPortal>
    with WidgetsBindingObserver {
  late final WebViewController _controller;
  StreamSubscription<List<ConnectivityResult>>? _networkSubscription;
  bool _viewportReady = false;
  bool _coldReloadIssued = false;
  bool _offlineShown = false;
  int _redirectAttempts = 0;
  String? _lastMainUrl;
  Size? _lastMetricsSize;
  double? _pinnedCssWidth;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _enterImmersive();
    SystemChrome.setPreferredOrientations(const <DeviceOrientation>[
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

    final PlatformWebViewControllerCreationParams params = Platform.isIOS
        ? WebKitWebViewControllerCreationParams(
            allowsInlineMediaPlayback: true,
            mediaTypesRequiringUserAction: const <PlaybackMediaTypes>{},
          )
        : const PlatformWebViewControllerCreationParams();
    _controller =
        WebViewController.fromPlatformCreationParams(
            params,
            onPermissionRequest: (WebViewPermissionRequest request) =>
                request.grant(),
          )
          ..setJavaScriptMode(JavaScriptMode.unrestricted)
          ..setBackgroundColor(Colors.black)
          ..setUserAgent(widget.agent.userAgent)
          ..enableZoom(false)
          ..setNavigationDelegate(_navigation());
    if (_controller.platform is WebKitWebViewController) {
      (_controller.platform as WebKitWebViewController)
          .setAllowsBackForwardNavigationGestures(true);
    }

    widget.notifications.onDestination = (String url) {
      final Uri? uri = Uri.tryParse(url);
      if (mounted && uri != null && uri.hasScheme) {
        _controller.loadRequest(uri);
      }
    };
    _networkSubscription = widget.probe.changes.listen((
      List<ConnectivityResult> states,
    ) {
      if (states.every(
        (ConnectivityResult state) => state == ConnectivityResult.none,
      )) {
        _goOffline();
      }
    });

    if (widget.coldLaunch) {
      _settleColdViewport();
    } else {
      _viewportReady = true;
      _controller.loadRequest(Uri.parse(widget.url));
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _consumePending());
  }

  void _enterImmersive() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  Future<void> _settleColdViewport() async {
    _enterImmersive();
    await Future<void>.delayed(const Duration(milliseconds: 335));
    if (!mounted) return;
    setState(() => _viewportReady = true);
    await _controller.loadRequest(Uri.parse(widget.url));
  }

  @override
  void didChangeMetrics() {
    if (!mounted) return;
    setState(() {});
    final Size size = View.of(context).physicalSize;
    final bool rotated =
        _lastMetricsSize != null &&
        ((_lastMetricsSize!.width < _lastMetricsSize!.height) !=
            (size.width < size.height));
    _lastMetricsSize = size;
    if (!rotated) return;
    _enterImmersive();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _enterImmersive();
      _consumePending();
    }
  }

  Future<void> _consumePending() async {
    final String? value = await widget.vault.consumePushUrl();
    final Uri? uri = value == null ? null : Uri.tryParse(value);
    if (mounted && uri != null && uri.hasScheme) {
      await _controller.loadRequest(uri);
    }
  }

  NavigationDelegate _navigation() {
    return NavigationDelegate(
      onPageStarted: (String url) {
        _lastMainUrl = url;
      },
      onPageFinished: (_) {
        _redirectAttempts = 0;
        _installShell();
        Future<void>.delayed(const Duration(milliseconds: 1185), () async {
          if (!mounted) return;
          setState(() {});
          _installShell();
          if (widget.coldLaunch && !_coldReloadIssued) {
            _coldReloadIssued = true;
            await _controller.reload();
          }
        });
      },
      onWebResourceError: (WebResourceError error) {
        if (error.errorCode == -999) return;
        final bool mainFrame = error.isForMainFrame ?? true;
        final String lower = error.description.toLowerCase();
        final bool redirectLoop =
            error.errorCode == -1007 ||
            lower.contains('too_many_redirects') ||
            lower.contains('too many redirects');
        if (redirectLoop && _lastMainUrl != null && _redirectAttempts < 5) {
          _redirectAttempts++;
          _controller.loadRequest(Uri.parse(_lastMainUrl!));
          return;
        }
        if (!mainFrame) return;
        _showOfflineAfterProbe();
      },
      onNavigationRequest: (NavigationRequest request) {
        final Uri? uri = Uri.tryParse(request.url);
        if (uri == null) return NavigationDecision.prevent;
        if (uri.scheme == 'javascript') return NavigationDecision.prevent;
        if (<String>{
          'http',
          'https',
          'about',
          'data',
          'blob',
        }.contains(uri.scheme)) {
          if (request.isMainFrame) _lastMainUrl = request.url;
          return NavigationDecision.navigate;
        }
        launchUrl(uri, mode: LaunchMode.externalApplication);
        return NavigationDecision.prevent;
      },
    );
  }

  Future<void> _showOfflineAfterProbe() async {
    if (_offlineShown) return;
    bool online = true;
    try {
      online = await widget.probe.canReachNetwork();
    } catch (_) {
      online = false;
    }
    if (online) return;
    _goOffline();
  }

  Future<void> _goOffline() async {
    if (_offlineShown || !mounted) return;
    _offlineShown = true;
    String current;
    try {
      current = await _controller.currentUrl() ?? widget.url;
    } catch (_) {
      current = widget.url;
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => SignalGapPage(
          probe: widget.probe,
          retryBuilder: (_) => AetherPortal(
            url: current,
            vault: widget.vault,
            probe: widget.probe,
            notifications: widget.notifications,
            agent: widget.agent,
          ),
        ),
      ),
    );
  }

  /// Single merged shell: insets, zoom lock, tap polish, keyboard lift,
  /// input 16px floor, a dark scrollbar tint, and a sky-blue selection
  /// highlight. Inline playback is left to
  /// WKWebView.allowsInlineMediaPlayback — no JS autoplay observer.
  /// Viewport width is pinned once so rotation does not autosize the page.
  void _installShell() {
    if (!mounted) return;
    final MediaQueryData media = MediaQuery.of(context);
    _pinnedCssWidth ??= (media.size.width - media.viewPadding.horizontal)
        .clamp(320.0, 430.0);
    final String width = _pinnedCssWidth!.round().toString();
    // Partner pages read these twelve custom properties by name. Assembled
    // at runtime so the contiguous `:root{--safe-area-inset-*:0px...}`
    // block does not sit in the binary as a single literal.
    const List<String> insetNames = <String>[
      'safe-area-inset-top',
      'safe-area-inset-right',
      'safe-area-inset-bottom',
      'safe-area-inset-left',
      'sat',
      'sar',
      'sab',
      'sal',
      'safe-top',
      'safe-right',
      'safe-bottom',
      'safe-left',
    ];
    final String insetRule =
        ':root{${insetNames.map((String n) => '--$n:0px!important;').join()}}';
    _controller.runJavaScript('''
(() => {
  const root = window;
  const layoutWidth = $width;
  if (root.__spireShell) {
    if (typeof root.__spireShellRefresh === 'function') root.__spireShellRefresh();
    return;
  }
  root.__spireShell = true;
  const sheetId = 'spire-shell-sheet';
  const css = [
    '::-webkit-scrollbar{width:6px;height:6px;}',
    '::-webkit-scrollbar-thumb{background:rgba(14,42,92,.45);border-radius:4px;}',
    '*{-webkit-tap-highlight-color:transparent!important;}',
    'input,textarea,select,[contenteditable="true"]{',
    'font-size:max(1em,16px)!important;}',
    'html,body{overscroll-behavior:none!important;',
    'overscroll-behavior-y:none!important;}',
    '*:not(input):not(textarea):not([contenteditable="true"]){',
    '-webkit-touch-callout:none!important;}',
    '$insetRule',
    '::selection{background:rgba(79,160,234,.28);}'
  ].join('');
  const kbOpen = () => {
    const visual = root.visualViewport;
    return !!visual && visual.height < root.innerHeight * 0.71;
  };
  const pinViewport = () => {
    const host = document.head || document.documentElement;
    if (!host) return;
    let vp = document.querySelector('meta[name="viewport"]');
    if (!vp) {
      vp = document.createElement('meta');
      vp.setAttribute('name', 'viewport');
      host.appendChild(vp);
    }
    if (vp.getAttribute('data-spire-pin') === '1') return;
    vp.setAttribute('data-spire-pin', '1');
    vp.setAttribute('content',
      'width=' + layoutWidth + ', initial-scale=1.0, maximum-scale=1.0, ' +
      'minimum-scale=1.0, user-scalable=no, viewport-fit=cover');
  };
  const paint = () => {
    if (kbOpen()) return;
    const host = document.head || document.documentElement;
    if (!host) return;
    pinViewport();
    let sheet = document.getElementById(sheetId);
    if (!sheet) {
      sheet = document.createElement('style');
      sheet.id = sheetId;
      host.appendChild(sheet);
    }
    sheet.textContent = css;
  };
  const later = () => {
    root.setTimeout(paint, 190);
    root.setTimeout(paint, 710);
  };
  const halt = (e) => { e.preventDefault(); };
  const editable = (node) => !!node && (
    node.matches?.('input, textarea, select, [contenteditable="true"]')
  );
  let lastTap = 0;
  document.addEventListener('touchend', (e) => {
    const now = Date.now();
    if (now - lastTap <= 265) e.preventDefault();
    lastTap = now;
  }, {passive: false});
  document.addEventListener('touchmove', (e) => {
    if (e.scale !== undefined && e.scale !== 1) e.preventDefault();
  }, {passive: false});
  document.addEventListener('focusin', (event) => {
    if (!editable(event.target)) return;
    root.setTimeout(() => {
      const active = document.activeElement;
      if (editable(active)) active.scrollIntoView({behavior: 'auto', block: 'nearest'});
    }, 425);
  }, true);
  ['gesturestart', 'gesturechange', 'gestureend'].forEach((t) =>
    document.addEventListener(t, halt, {passive: false}));
  ['pushState', 'replaceState'].forEach((name) => {
    const original = history[name];
    history[name] = function(...args) {
      const result = original.apply(this, args);
      later();
      return result;
    };
  });
  root.addEventListener('popstate', later);
  paint();
  root.__spireShellRefresh = paint;
  root.setInterval(paint, 2750);
})();
''');
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _networkSubscription?.cancel();
    widget.notifications.onDestination = null;
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final EdgeInsets safe = MediaQuery.of(context).viewPadding;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, _) async {
        if (!didPop && await _controller.canGoBack()) {
          await _controller.goBack();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        resizeToAvoidBottomInset: false,
        body: _viewportReady
            ? Padding(
                padding: EdgeInsets.only(
                  top: safe.top,
                  bottom: safe.bottom,
                  left: safe.left,
                  right: safe.right,
                ),
                child: WebViewWidget(controller: _controller),
              )
            : const ColoredBox(color: Colors.black),
      ),
    );
  }
}
