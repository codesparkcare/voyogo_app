import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../features/auth/services/user_session_service.dart';
import '../constants/api_endpoints.dart';

class VoyogoNavItem {
  final String key;
  final String label;
  final IconData icon;
  final String path;

  const VoyogoNavItem({
    required this.key,
    required this.label,
    required this.icon,
    required this.path,
  });
}

const List<VoyogoNavItem> voyogoNavItems = [
  VoyogoNavItem(key: 'flights', label: 'Flights', icon: Icons.flight, path: '/'),
  VoyogoNavItem(key: 'hotels', label: 'Hotels', icon: Icons.domain, path: '/hotels'),
  VoyogoNavItem(key: 'holidays', label: 'Holidays', icon: Icons.beach_access, path: '/holidays'),
  VoyogoNavItem(key: 'visas', label: 'Visas', icon: Icons.badge_outlined, path: '/visa'),
  VoyogoNavItem(key: 'forex', label: 'Forex', icon: Icons.currency_exchange, path: '/forex'),
  VoyogoNavItem(key: 'cruises', label: 'Cruises', icon: Icons.directions_boat, path: '/cruises'),
  VoyogoNavItem(key: 'cabs', label: 'Cabs', icon: Icons.local_taxi, path: '/cabs'),
  VoyogoNavItem(key: 'franchise', label: 'Franchise Partner', icon: Icons.handshake, path: '/franchise'),
  VoyogoNavItem(key: 'business', label: 'Voyogo Business', icon: Icons.business_center, path: '/franchise/login'),
];

class VoyogoNavDrawer extends StatefulWidget {
  final String activeKey;
  final VoidCallback? onSelectFlights;
  final VoidCallback? onSelectHotels;
  final VoidCallback? onLoginTap;

  const VoyogoNavDrawer({
    super.key,
    required this.activeKey,
    this.onSelectFlights,
    this.onSelectHotels,
    this.onLoginTap,
  });

  @override
  State<VoyogoNavDrawer> createState() => _VoyogoNavDrawerState();

  static void openVoyogoLogin(BuildContext context) {
    if (UserSessionService.instance.currentUser.value != null) {
      context.push('/profile');
    } else {
      context.push('/login');
    }
  }
}

class _VoyogoNavDrawerState extends State<VoyogoNavDrawer> {
  bool _showVoyogoBusiness = true;

  @override
  void initState() {
    super.initState();
    _fetchAppSettings();
  }

  Future<void> _fetchAppSettings() async {
    try {
      final cacheBuster = DateTime.now().millisecondsSinceEpoch;
      final response = await Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 5),
          receiveTimeout: const Duration(seconds: 5),
        ),
      ).get(
        '${ApiEndpoints.appSettings}?t=$cacheBuster',
        options: Options(
          headers: const {
            'Cache-Control': 'no-cache, no-store, must-revalidate',
            'Pragma': 'no-cache',
            'Expires': '0',
          },
        ),
      );
      final data = response.data;
      if (data is Map && data['success'] == true && data['data'] is Map) {
        final enabled = data['data']['show_voyogo_business_flutter'];
        if (enabled is bool && mounted) {
          setState(() => _showVoyogoBusiness = enabled);
        }
      }
    } catch (_) {
      // Keep default visibility if settings endpoint is unreachable.
    }
  }

  static const Color _drawerBg = Color(0xFF09204B);
  static const Color _headerBg = Color(0xFF061633);
  static const Color _limeIcon = Color(0xFF78B722);
  static const Color _limeDark = Color(0xFF4A7A12);
  static const Color _activeText = Color(0xFFA0D454);
  static const Color _headingMuted = Color(0xFF94A3B8);

  Future<void> _launchExternal(String uriStr) async {
    final uri = Uri.parse(uriStr);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void _handleItemTap(BuildContext context, VoyogoNavItem item) {
    Navigator.of(context).pop();

    if (item.key == 'flights') {
      if (widget.onSelectFlights != null) {
        widget.onSelectFlights!();
      } else {
        context.go('/');
      }
      return;
    }

    if (item.key == 'hotels') {
      if (widget.onSelectHotels != null) {
        widget.onSelectHotels!();
      } else {
        context.push('/hotels/search');
      }
      return;
    }

    final targetUrl = '${ApiEndpoints.liveBaseUrl}${item.path}';
    if (widget.activeKey == item.key) return;
    context.push(
      '/web',
      extra: {
        'title': item.label,
        'url': targetUrl,
        'activeKey': item.key,
        'openLogin': false,
      },
    );
  }

  void _handleLoginTap(BuildContext context) {
    Navigator.of(context).pop();
    if (widget.onLoginTap != null) {
      widget.onLoginTap!();
      return;
    }
    VoyogoNavDrawer.openVoyogoLogin(context);
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final drawerWidth = screenWidth * 0.86 < 310 ? screenWidth * 0.86 : 310.0;

    return Drawer(
      width: drawerWidth,
      backgroundColor: _drawerBg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      child: Column(
        children: [
          // Header
          Container(
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 14,
              bottom: 14,
              left: 20,
              right: 18,
            ),
            decoration: BoxDecoration(
              color: _headerBg,
              border: Border(
                bottom: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Image.asset(
                  'assets/images/logo.png',
                  height: 40,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Text(
                    'Voyogo',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                InkWell(
                  onTap: () => Navigator.of(context).pop(),
                  borderRadius: BorderRadius.circular(17),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.close, color: Colors.white, size: 17),
                  ),
                ),
              ],
            ),
          ),

          // Scrollable Drawer Body
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
              children: [
                // Login / Sign Up CTA Button
                Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [_limeIcon, _limeDark],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: _limeIcon.withValues(alpha: 0.35),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _handleLoginTap(context),
                      borderRadius: BorderRadius.circular(10),
                      child: ValueListenableBuilder<VoyogoUser?>(
                        valueListenable: UserSessionService.instance.currentUser,
                        builder: (context, user, _) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  user != null ? Icons.account_circle : Icons.person,
                                  color: Colors.white,
                                  size: 16,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    user != null ? user.fullName : 'Login / Sign Up',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),

                // ALL TRAVEL SERVICES
                const Padding(
                  padding: EdgeInsets.fromLTRB(4, 18, 0, 8),
                  child: Text(
                    'ALL TRAVEL SERVICES',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: _headingMuted,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),

                ...voyogoNavItems
                    .where((item) => item.key != 'business' || _showVoyogoBusiness)
                    .map((item) {
                  final isActive = item.key == widget.activeKey;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Material(
                      color: isActive
                          ? _limeIcon.withValues(alpha: 0.18)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        onTap: () => _handleItemTap(context, item),
                        borderRadius: BorderRadius.circular(10),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 9,
                          ),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 26,
                                child: Icon(
                                  item.icon,
                                  size: 17,
                                  color: _limeIcon,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  item.label,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: isActive
                                        ? _activeText
                                        : const Color(0xFFE2E8F0),
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right,
                                size: 15,
                                color: Color(0xFF64748B),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),

                // 24X7 CUSTOMER SUPPORT
                const Padding(
                  padding: EdgeInsets.fromLTRB(4, 16, 0, 8),
                  child: Text(
                    '24X7 CUSTOMER SUPPORT',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: _headingMuted,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),

                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.05),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.1),
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    children: [
                      InkWell(
                        onTap: () => _launchExternal('tel:+918098999096'),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Icon(Icons.headset_mic, size: 16, color: _limeIcon),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '+91 8098999096',
                                  style: TextStyle(
                                    color: Color(0xFFE2E8F0),
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      InkWell(
                        onTap: () => _launchExternal('mailto:support@voyogos.com'),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Icon(Icons.email, size: 16, color: _limeIcon),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'support@voyogos.com',
                                  style: TextStyle(
                                    color: Color(0xFFE2E8F0),
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
