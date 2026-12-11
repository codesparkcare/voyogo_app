import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../features/auth/services/user_session_service.dart';
import '../constants/app_colors.dart';
import 'voyogo_nav_drawer.dart';

class VoyogoHeader extends StatelessWidget {
  final bool showBackButton;
  final VoidCallback? onBackPressed;
  final VoidCallback? onMenuPressed;
  final GlobalKey<ScaffoldState>? scaffoldKey;

  const VoyogoHeader({
    super.key,
    this.showBackButton = false,
    this.onBackPressed,
    this.onMenuPressed,
    this.scaffoldKey,
  });

  Future<void> _callSupport() async {
    final uri = Uri.parse('tel:+918098999096');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _handleBack(BuildContext context) {
    if (onBackPressed != null) {
      onBackPressed!();
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  void _handleMenu(BuildContext context) {
    if (onMenuPressed != null) {
      onMenuPressed!();
    } else if (scaffoldKey?.currentState != null) {
      scaffoldKey!.currentState?.openEndDrawer();
    } else {
      Scaffold.of(context).openEndDrawer();
    }
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.of(context).padding.top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 1. TOP GREEN UTILITY STRIP (Extends into System Status Bar)
          Container(
            decoration: const BoxDecoration(
              gradient: AppColors.topBarGradient,
            ),
            padding: EdgeInsets.only(
              top: topInset + 4,
              bottom: 6,
              left: 14,
              right: 14,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: InkWell(
                    onTap: _callSupport,
                    borderRadius: BorderRadius.circular(4),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.headset_mic_rounded, size: 14, color: Colors.white),
                          SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              '24x7 Support: +91 8098999096',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.1,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: () {
                    // Currency / Country selector modal or feedback
                  },
                  borderRadius: BorderRadius.circular(4),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(Icons.language_rounded, size: 14, color: Colors.white),
                        SizedBox(width: 4),
                        Text(
                          'India (INR ₹)',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.1,
                          ),
                        ),
                        SizedBox(width: 2),
                        Icon(Icons.keyboard_arrow_down_rounded, size: 14, color: Colors.white70),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 2. MAIN NAVY BRAND HEADER BAR
          Container(
            decoration: BoxDecoration(
              gradient: AppColors.headerNavyGradient,
              border: Border(
                bottom: BorderSide(
                  color: Colors.white.withValues(alpha: 0.08),
                  width: 1,
                ),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              children: [
                // Back Button (if applicable)
                if (showBackButton) ...[
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _handleBack(context),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.arrow_back_rounded,
                          color: Colors.white,
                          size: 19,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],

                // Voyogo Brand Logo
                GestureDetector(
                  onTap: () {
                    if (GoRouter.of(context).state.matchedLocation != '/') {
                      context.go('/');
                    }
                  },
                  child: Image.asset(
                    'assets/images/logo.png',
                    height: 32,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Text(
                          'Skyplanet\'s ',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 10,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                        Text(
                          'Voyogo',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const Spacer(),

                // Action Buttons: Login + Menu
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Sleek Login Pill
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => VoyogoNavDrawer.openVoyogoLogin(context),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.primaryGreen,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.25),
                              width: 0.8,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.1),
                                blurRadius: 4,
                                offset: const Offset(0, 1),
                              ),
                            ],
                          ),
                          child: ValueListenableBuilder<VoyogoUser?>(
                            valueListenable: UserSessionService.instance.currentUser,
                            builder: (context, user, _) {
                              final label = user != null
                                  ? (user.firstName.isNotEmpty ? user.firstName : 'Profile')
                                  : 'Login';
                              return Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    user != null ? Icons.account_circle : Icons.person_outline_rounded,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    label,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Glassmorphic Menu Toggle Button
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => _handleMenu(context),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.18),
                              width: 0.8,
                            ),
                          ),
                          child: const Icon(
                            Icons.menu_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
