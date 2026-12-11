import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../constants/app_colors.dart';
import 'voyogo_nav_drawer.dart';

class VoyogoWebScreen extends StatefulWidget {
  final String title;
  final String url;
  final String activeKey;
  final bool openLogin;

  const VoyogoWebScreen({
    super.key,
    required this.title,
    required this.url,
    this.activeKey = '',
    this.openLogin = false,
  });

  @override
  State<VoyogoWebScreen> createState() => _VoyogoWebScreenState();
}

class _VoyogoWebScreenState extends State<VoyogoWebScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late final WebViewController _controller;
  double _progress = 0.0;
  bool _triggeredLogin = false;

  void _hideWebHeader() {
    _controller.runJavaScript('''
      (function() {
        if (!document.getElementById('voyogo-app-hide-header') && document.head) {
          var style = document.createElement('style');
          style.id = 'voyogo-app-hide-header';
          style.innerHTML = 'header, nav, .top-strip, .vy-mobile-services-bar, .vy-services-bar-inner, .mobile-menu-btn, .menu-toggle, .top-bar, .topbar, .site-header, .main-header, .navbar, .header-wrapper, .service-tabs, .services-bar, .nav-services { display: none !important; height: 0 !important; border: none !important; box-shadow: none !important; overflow: hidden !important; } body, main { padding-top: 0 !important; margin-top: 0 !important; }';
          document.head.appendChild(style);
        }
        document.querySelectorAll('*').forEach(function(el) {
          var cs = window.getComputedStyle(el);
          if ((cs.position === 'fixed' || cs.position === 'sticky') && el.getBoundingClientRect().height <= 6 && el.getBoundingClientRect().top < 150) {
            el.style.setProperty('display', 'none', 'important');
          }
        });
      })();
    ''');
  }

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (int progress) {
            if (mounted) {
              setState(() => _progress = progress / 100.0);
            }
            if (progress >= 15) {
              _hideWebHeader();
            }
          },
          onPageFinished: (String url) {
            if (mounted && _progress < 1.0) {
              setState(() => _progress = 1.0);
            }
            _hideWebHeader();
            if (widget.openLogin && !_triggeredLogin) {
              _triggeredLogin = true;
              _controller.runJavaScript('''
                (function() {
                  if (typeof window.triggerBookingLogin === 'function') {
                    window.triggerBookingLogin();
                  } else {
                    var btn = document.getElementById('loginModalBtn');
                    if (btn) btn.click();
                  }
                })();
              ''');
            }
          },
          onNavigationRequest: (NavigationRequest request) {
            final uri = Uri.tryParse(request.url);
            if (uri != null &&
                (uri.scheme == 'tel' ||
                    uri.scheme == 'mailto' ||
                    uri.scheme == 'whatsapp')) {
              launchUrl(uri, mode: LaunchMode.externalApplication);
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      endDrawer: VoyogoNavDrawer(activeKey: widget.activeKey),
      appBar: AppBar(
        backgroundColor: AppColors.headerNavy,
        foregroundColor: Colors.white,
        title: Text(
          widget.title,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Reload',
            onPressed: () => _controller.reload(),
          ),
          IconButton(
            icon: const Icon(Icons.menu),
            tooltip: 'Menu',
            onPressed: () => _scaffoldKey.currentState?.openEndDrawer(),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_progress < 1.0)
            LinearProgressIndicator(
              value: _progress,
              minHeight: 3,
              backgroundColor: AppColors.headerNavy,
              color: AppColors.primaryGreen,
            ),
          Expanded(child: WebViewWidget(controller: _controller)),
        ],
      ),
    );
  }
}
