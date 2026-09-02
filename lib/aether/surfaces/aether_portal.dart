import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import '../currents/nimbus_probe.dart';
import '../currents/sky_agent.dart';
import '../keep/bolt_relay.dart';
import '../keep/spire_vault.dart';
import '../veil/nimbus_link.dart';
import '../veil/spire_trace.dart';
import 'signal_gap_page.dart';

/// Schemes the portal renders itself. Everything else is a hand-off to the OS.
const Set<String> _inAppSchemes = <String>{
  '',
  'http',
  'https',
  'about',
  'data',
  'blob',
};

class AetherPortal extends StatefulWidget {
  const AetherPortal({
    super.key,
    required this.url,
    required this.vault,
    required this.notifications,
    required this.probe,
    required this.agent,
    this.coldLaunch = false,
  });

  final String url;
  final SpireVault vault;
  final BoltRelay notifications;
  final NimbusProbe probe;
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
  int _pagesFinished = 0;
  int _blankRetries = 0;
  String? _lastMainUrl;
  Size? _lastMetricsSize;
  double? _pinnedCssWidth;

  /// Held in a field so the relay is handed the same callback that dispose
  /// later checks for before clearing it.
  late final void Function(String url) _tapSink = _onTapDestination;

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

    widget.notifications.onDestination = _tapSink;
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
      _open(widget.url);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _drainQueued());
  }

  void _enterImmersive() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  /// On a cold launch the WebView exists before the window reports its final
  /// metrics, so the page can lay out against the wrong width. Let the metrics
  /// settle, then load the destination exactly once.
  Future<void> _settleColdViewport() async {
    _enterImmersive();
    await Future<void>.delayed(const Duration(milliseconds: 335));
    if (!mounted) return;
    setState(() => _viewportReady = true);
    await _open(widget.url);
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
      _drainQueued();
    }
  }

  /// Opens a destination parked by a tap that arrived while this page was not
  /// on screen — the invite screen was up, or the isolate was suspended and the
  /// handler ran before the portal attached its callback.
  Future<void> _drainQueued() async {
    final String? queued = await widget.vault.takeQueuedUrl();
    if (queued != null) await _open(queued);
  }

  void _onTapDestination(String url) => unawaited(_open(url));

  /// The single place a URL enters the WebView, so every destination — first
  /// load, push tap or offline retry — is validated the same way and opens
  /// in-app rather than in Safari.
  Future<void> _open(String url) async {
    final String? destination = NimbusLink.normalize(url);
    final Uri? uri = destination == null ? null : Uri.tryParse(destination);
    if (!mounted || uri == null) {
      spireTrace(() => '[SPIRE.PORTAL] cannot open "$url"');
      return;
    }
    spireTrace(() => '[SPIRE.PORTAL] load $destination');
    _lastMainUrl = uri.toString();
    _redirectAttempts = 0;
    await _controller.loadRequest(uri);
  }

  NavigationDelegate _navigation() {
    return NavigationDelegate(
      onPageStarted: (String url) {
        _lastMainUrl = url;
      },
      onPageFinished: (String url) {
        _redirectAttempts = 0;
        _pagesFinished++;
        spireTrace(() => '[SPIRE.PORTAL] finished $url');
        _installShell();
        Future<void>.delayed(const Duration(milliseconds: 1185), () async {
          if (!mounted) return;
          setState(() {});
          _installShell();
          await _recoverBlankColdLaunch();
        });
      },
      onWebResourceError: (WebResourceError error) {
        final bool mainFrame = error.isForMainFrame ?? true;
        spireTrace(
          () =>
              '[SPIRE.PORTAL] error ${error.errorCode} main=$mainFrame '
              '${error.description}',
        );
        if (error.errorCode == -999) {
          _recoverCancelledFirstLoad(mainFrame);
          return;
        }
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
        final String target = request.url;
        final String scheme = _schemeOf(target);
        if (scheme == 'javascript') return NavigationDecision.prevent;

        // Decided on the scheme alone, never on whether `Uri` can parse the
        // whole thing. Dart's parser is stricter than WebKit's, so redirect
        // targets carrying characters it rejects used to be cancelled here and
        // the destination never opened — an http hop in a chain is a normal
        // navigation and has to go through untouched.
        if (_inAppSchemes.contains(scheme)) {
          if (request.isMainFrame) _lastMainUrl = target;
          return NavigationDecision.navigate;
        }

        final Uri? external = Uri.tryParse(target);
        spireTrace(() => '[SPIRE.PORTAL] handing off scheme=$scheme');
        if (external != null) {
          launchUrl(external, mode: LaunchMode.externalApplication);
        }
        return NavigationDecision.prevent;
      },
    );
  }

  /// A relative target reports an empty scheme; WebKit resolves those itself.
  static String _schemeOf(String url) {
    final int colon = url.indexOf(':');
    if (colon <= 0) return '';
    final String head = url.substring(0, colon);
    return RegExp(r'^[A-Za-z][A-Za-z0-9+.-]*$').hasMatch(head)
        ? head.toLowerCase()
        : '';
  }

  /// A cancelled load is normally routine — it is what WebKit reports whenever a
  /// navigation supersedes another. When it cancels the *first* main-frame load
  /// though, nothing ever renders and no page-finished callback arrives to
  /// recover from, so the destination is re-issued once.
  Future<void> _recoverCancelledFirstLoad(bool mainFrame) async {
    if (!mainFrame || _pagesFinished > 0 || _blankRetries >= 1) return;
    final String destination = _lastMainUrl ?? widget.url;
    _blankRetries++;
    await Future<void>.delayed(const Duration(milliseconds: 420));
    if (!mounted || _pagesFinished > 0) return;
    spireTrace(() => '[SPIRE.PORTAL] first load was cancelled, re-issuing');
    await _open(destination);
  }

  /// The cold launch used to end in an unconditional reload, which re-requested
  /// the tapped URL — fine for a plain page, destructive for a one-time link.
  /// Reload only when the first load really produced an empty document.
  Future<void> _recoverBlankColdLaunch() async {
    if (!widget.coldLaunch || _coldReloadIssued || !mounted) return;
    _coldReloadIssued = true;
    final Object? measured;
    try {
      measured = await _controller.runJavaScriptReturningResult(
        'document.body ? document.body.scrollHeight : 0',
      );
    } catch (_) {
      return;
    }
    final double height = switch (measured) {
      num value => value.toDouble(),
      String value => double.tryParse(value) ?? 1,
      _ => 1,
    };
    if (height > 0 || !mounted) return;
    await _controller.reload();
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
            notifications: widget.notifications,
            probe: widget.probe,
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
    // Only if it is still ours: the offline retry mounts a fresh portal that
    // has already claimed the relay by the time this one tears down.
    if (widget.notifications.onDestination == _tapSink) {
      widget.notifications.onDestination = null;
    }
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
