// lib/MainNavScreen.dart

import 'package:astrologer_app/core/config/theme_config.dart';
import 'package:astrologer_app/core/utils/size_config.dart';
import 'package:astrologer_app/features/HomeScreen.dart';
import 'package:astrologer_app/features/Settings/ImmprtantNoticeScreen.dart';
import 'package:astrologer_app/features/account/AstrologerSideDrawer.dart';
import 'package:astrologer_app/features/account/WalletScreen.dart';
import 'package:astrologer_app/features/reports/MainReportsScreen.dart';
import 'package:astrologer_app/model/last_call_list_model.dart';
import 'package:astrologer_app/service/apiService.dart';
import 'package:astrologer_app/core/widgets/active_call_floating_card.dart';
import 'package:astrologer_app/features/Settings/ImmprtantNoticeScreen.dart';
import 'package:flutter/material.dart';

class MainNavScreen extends StatefulWidget {
  const MainNavScreen({super.key});

  @override
  State<MainNavScreen> createState() => _MainNavScreenState();
}

class _MainNavScreenState extends State<MainNavScreen> {
  Data2? _activeCall;
  final _api = ApiService();

  @override
  void initState() {
    super.initState();
    _loadActiveCall();
  }

  Future<void> _loadActiveCall() async {
    try {
      final res = await _api.lastCallList();
      if (!mounted) return;
      setState(() {
        _activeCall = (res?.result == true && res?.data2?.status == 'accept_astro') ? res!.data2 : null;
      });
    } catch (_) {}
  }

  int _currentIndex = 0;

  final List<Widget> _pages = const [
    HomeScreen(),
    MainReportsScreen(page: ''),
    WalletScreen(),
    NotificationScreen(),
    AstrologerProfileScreen(),
  ];

  static const List<_NavItem> _navItems = [
    _NavItem(label: 'Home',    activeIcon: Icons.home_rounded,                    inactiveIcon: Icons.home_outlined),
    _NavItem(label: 'Orders',  activeIcon: Icons.shopping_cart_rounded,           inactiveIcon: Icons.shopping_cart_outlined),
    _NavItem(label: 'Wallet',  activeIcon: Icons.account_balance_wallet_rounded,  inactiveIcon: Icons.account_balance_wallet_outlined),
    _NavItem(label: 'Notice',  activeIcon: Icons.notifications_rounded,           inactiveIcon: Icons.notifications_outlined),
    _NavItem(label: 'Profile', activeIcon: Icons.person_rounded,                  inactiveIcon: Icons.person_outline),
  ];

  void _resumeActiveCall() {
    if (_activeCall == null) return;
    final d = _activeCall!;

    // TODO: wire real navigation — needs ChatScreen/AudioCallScreen params
    // matched against what Data2 actually provides (channelId, userId,
    // userName, userAvatar, fb_channel_id/token, etc.)
    switch (d.callType?.toLowerCase()) {
      case 'audio':
        break;
      case 'video':
        break;
      default:
        break;
    }
  }

  Future<void> _endActiveCall() async {
    if (_activeCall == null) return;
    setState(() => _activeCall = null);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.bg,
      body: Stack(
        children: [
          IndexedStack(index: _currentIndex, children: _pages),

          if (_activeCall != null)
            ActiveCallFloatingCard(
              data2    : _activeCall,
              onTap    : _resumeActiveCall,
              onDismiss: _endActiveCall,
            ),
        ],
      ),
      bottomNavigationBar: _BottomNav(
        currentIndex: _currentIndex,
        items       : _navItems,
        onTap: (index) => setState(() => _currentIndex = index),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Custom bottom nav — gradient pill active indicator
// ─────────────────────────────────────────────────────────────────────────────

class _BottomNav extends StatelessWidget {
  final int              currentIndex;
  final List<_NavItem>   items;
  final ValueChanged<int> onTap;

  const _BottomNav({
    required this.currentIndex,
    required this.items,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.divider, width: 0.8)),
        boxShadow: [
          BoxShadow(color: AppTheme.divinPurple.withOpacity(0.06), blurRadius: 12, offset: const Offset(0, -4)),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: FigmaSize.h(64),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(
              items.length,
              (i) => _NavTile(
                item    : items[i],
                isActive: i == currentIndex,
                c       : c,
                onTap   : () => onTap(i),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  final _NavItem      item;
  final bool          isActive;
  final AppColors     c;
  final VoidCallback  onTap;

  const _NavTile({
    required this.item,
    required this.isActive,
    required this.c,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap    : onTap,
      behavior : HitTestBehavior.opaque,
      child    : SizedBox(
        width: FigmaSize.w(66),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: isActive
                    ? const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinPurple])
                    : null,
                boxShadow: isActive
                    ? [BoxShadow(color: AppTheme.divinPurple.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 3))]
                    : null,
              ),
              child: Icon(
                isActive ? item.activeIcon : item.inactiveIcon,
                color: isActive ? Colors.white : c.subText,
                size : FigmaSize.w(20),
              ),
            ),
            SizedBox(height: FigmaSize.h(4)),
            Text(
              item.label,
              style: TextStyle(
                fontSize  : FigmaSize.w(10.5),
                color     : isActive ? AppTheme.divinPurple : c.subText,
                fontWeight: isActive ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem {
  final String   label;
  final IconData activeIcon;
  final IconData inactiveIcon;

  const _NavItem({
    required this.label,
    required this.activeIcon,
    required this.inactiveIcon,
  });
}