import 'dart:convert';

import 'package:astrologer_app/core/config/theme_config.dart';
import 'package:astrologer_app/features/DivinIQSupportScreen.dart';
import 'package:astrologer_app/features/HomeScreen.dart';
import 'package:astrologer_app/features/Settings/MainSettingScreen.dart';
import 'package:astrologer_app/features/Settings/MyCommunityScreen.dart';
import 'package:astrologer_app/features/Settings/MyReviewScreen.dart';
import 'package:astrologer_app/features/account/CompleteProfileScreen.dart';
import 'package:astrologer_app/features/account/LoginScreen.dart';
import 'package:astrologer_app/features/account/SupportChatScreen.dart';
import 'package:astrologer_app/features/account/ThemeAppearanceScreen.dart';
import 'package:astrologer_app/features/account/WalletScreen.dart';
import 'package:astrologer_app/features/account/WeeklyRankingScreen.dart';
import 'package:astrologer_app/features/live/GoLiveScreen.dart';
import 'package:astrologer_app/model/astrologerProfileModel.dart';
import 'package:astrologer_app/service/apiService.dart';
import 'package:flutter/material.dart';
import 'package:astrologer_app/core/utils/size_config.dart';
import 'package:package_info_plus/package_info_plus.dart';

class AstrologerProfileScreen extends StatefulWidget {
  const AstrologerProfileScreen({super.key});

  @override
  State<AstrologerProfileScreen> createState() =>
      _AstrologerProfileScreenState();
}

class _AstrologerProfileScreenState extends State<AstrologerProfileScreen> {
  Astrologer? astrologerData;
  bool isLoading = true;
   String _appVersion = ''; // ← new

  @override
  void initState() {
    super.initState();
    fetchAstrologerProfile();
        _loadAppVersion(); // ← new

  }
  Future<void> _loadAppVersion() async {
    final info = await PackageInfo.fromPlatform();
    if (mounted) {
      setState(() => _appVersion = 'Version ${info.version} (${info.buildNumber})');
    }
  }

  void fetchAstrologerProfile() async {
    try {
      var response = await ApiService().get_astrologer_profile();
      setState(() {
        astrologerData = response.results.isNotEmpty ? response.results[0] : null;
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
      print("Exception: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        title: const Text('Astrologer Profile', style: TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: AppTheme.divinPurple,
        foregroundColor: Colors.white,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [AppTheme.divinPurple, Color(0xFF5B2569)],
            ),
          ),
        ),
      ),
      body: isLoading
          ? Center(child: CircularProgressIndicator(color: AppTheme.divinPurple))
          : Column(
              children: [
                /// PROFILE HEADER — gradient card
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: FigmaSize.w(18),
                    vertical: FigmaSize.h(18),
                  ),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft, end: Alignment.bottomRight,
                      colors: [AppTheme.divinPurple, Color(0xFF5B2569)],
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        height: FigmaSize.h(64),
                        width: FigmaSize.w(64),
                        padding: const EdgeInsets.all(2.2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            colors: [AppTheme.divinGolden, Colors.white],
                          ),
                        ),
                        child: ClipOval(
                          child: Container(
                            color: Colors.white24,
                            child: (astrologerData?.profileImg?.isNotEmpty == true)
                                ? Image.network(
                                    astrologerData!.profileImg!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => const Icon(Icons.person, color: Colors.white, size: 30),
                                  )
                                : const Icon(Icons.person, color: Colors.white, size: 30),
                          ),
                        ),
                      ),
                      SizedBox(width: FigmaSize.w(13)),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "${astrologerData?.displayname ?? ''}",
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: FigmaSize.w(15),
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(height: FigmaSize.h(4)),
                            Text(
                              "${astrologerData?.email ?? ''}",
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: FigmaSize.w(11.5),
                                color: Colors.white.withOpacity(0.8),
                              ),
                            ),
                            SizedBox(height: FigmaSize.h(2)),
                            Text(
                              "${astrologerData?.number ?? ''}",
                              style: TextStyle(
                                fontSize: FigmaSize.w(11.5),
                                color: Colors.white.withOpacity(0.8),
                              ),
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          if (astrologerData != null) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => CompleteProfileScreen(astrologerData: astrologerData!),
                              ),
                            );
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.16),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.edit_rounded, color: Colors.white, size: 17),
                        ),
                      ),
                    ],
                  ),
                ),

                /// MENU LIST
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.symmetric(vertical: FigmaSize.h(14), horizontal: FigmaSize.w(14)),
                    children: [
                      _menuItem(
                        icon: Icons.person_outline_rounded,
                        title: "Complete Your Profile",
                        c: c,
                        colors: const [AppTheme.divinGolden, AppTheme.divinPurple],
                        onTap: astrologerData == null
                            ? null
                            : () => _go(context, CompleteProfileScreen(astrologerData: astrologerData!)),
                      ),
                      _menuItem(
                        icon: Icons.account_balance_wallet_outlined,
                        title: "Wallet",
                        c: c,
                        colors: const [AppTheme.divinOrange, AppTheme.divinGolden],
                        onTap: () => _go(context, WalletScreen()),
                      ),
                      _menuItem(
                        icon: Icons.support_agent_outlined,
                        title: "Support Chat",
                        c: c,
                        colors: const [AppTheme.divinMagenta, AppTheme.divinPurple],
                        onTap: () => _go(context, SupportChatScreen()),
                      ),
                      _menuItem(
                        icon: Icons.star_border_rounded,
                        title: "My Reviews",
                        c: c,
                        colors: const [AppTheme.divinGolden, AppTheme.divinPurple],
                        onTap: () => _go(context, MyReviewsScreen()),
                      ),
                      _menuItem(
                        icon: Icons.group_outlined,
                        title: "My Community",
                        c: c,
                        colors: const [AppTheme.divinOrange, AppTheme.divinGolden],
                        onTap: () => _go(context, MyCommunityFollowers()),
                      ),
                      _menuItem(
                        icon: Icons.settings_outlined,
                        title: "Settings",
                        c: c,
                        colors: const [AppTheme.divinMagenta, AppTheme.divinPurple],
                        onTap: () => _go(context, Mainsettingscreen()),
                      ),
                      _menuItem(
                        icon: Icons.dark_mode_outlined,
                        title: "Dark Mode",
                        c: c,
                        colors: const [AppTheme.divinGolden, AppTheme.divinPurple],
                        onTap: () => _go(context, AppearanceScreen()),
                      ),
                      const SizedBox(height: 8),
                      _logoutItem(c),
                    ],
                  ),
                ),

               /// VERSION
                Padding(
                  padding: EdgeInsets.symmetric(vertical: FigmaSize.h(12)),
                  child: Text(
                    _appVersion.isEmpty ? '' : _appVersion, // ← was "Version 11.424"
                    style: TextStyle(fontSize: FigmaSize.w(11), color: c.subText),
                  ),
                ),
              ],
            ),
    );
  }

  void _go(BuildContext context, Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  void _showLogoutModal(BuildContext context) {
    final c = context.colors;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) {
        return Container(
          padding: EdgeInsets.only(
            left: FigmaSize.w(20),
            right: FigmaSize.w(20),
            top: FigmaSize.h(20),
            bottom: MediaQuery.of(context).padding.bottom + FigmaSize.h(20),
          ),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: c.border,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              SizedBox(height: FigmaSize.h(20)),
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [AppTheme.divinMagenta.withOpacity(0.18), AppTheme.divinMagenta.withOpacity(0.06)],
                  ),
                ),
                child: const Icon(Icons.logout_rounded, color: AppTheme.divinMagenta, size: 28),
              ),
              SizedBox(height: FigmaSize.h(16)),
              Text(
                "Logout",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: c.text),
              ),
              SizedBox(height: FigmaSize.h(8)),
              Text(
                "Are you sure you want to logout from your account?",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, color: c.subText),
              ),
              SizedBox(height: FigmaSize.h(24)),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: BorderSide(color: c.border),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text("Cancel", style: TextStyle(color: c.text, fontWeight: FontWeight.w600)),
                    ),
                  ),
                  SizedBox(width: FigmaSize.w(12)),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _logout(context),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        backgroundColor: AppTheme.divinMagenta,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text(
                        "Logout",
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _logout(BuildContext context) async {
    await ApiService().Logout();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => LoginScreen()),
      (route) => false,
    );
  }

  /// MENU TILE — card with gradient icon badge
  Widget _menuItem({
    required IconData icon,
    required String title,
    required AppColors c,
    required List<Color> colors,
    required VoidCallback? onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.border),
        boxShadow: [
          BoxShadow(
            color: AppTheme.divinPurple.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft, end: Alignment.bottomRight,
                      colors: colors,
                    ),
                  ),
                  child: Icon(icon, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: FigmaSize.w(13),
                      fontWeight: FontWeight.w700,
                      color: c.text,
                    ),
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: c.subText, size: 22),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _logoutItem(AppColors c) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.divinMagenta.withOpacity(0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.divinMagenta.withOpacity(0.20)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _showLogoutModal(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.divinMagenta.withOpacity(0.14),
                  ),
                  child: const Icon(Icons.logout_rounded, color: AppTheme.divinMagenta, size: 20),
                ),
                const SizedBox(width: 13),
                Text(
                  "Logout",
                  style: TextStyle(
                    fontSize: FigmaSize.w(13),
                    fontWeight: FontWeight.w700,
                    color: AppTheme.divinMagenta,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}