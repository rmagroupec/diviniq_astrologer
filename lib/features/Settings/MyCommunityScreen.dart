// lib/features/Settings/MyCommunityScreen.dart
// ── Full API-connected community screen ──────────────────────────────────────
// Tabs: Followers · Favourites · Always Online (Loyal)
// ── DivinIQ theme + premium visual pass ───────────────────────────────────────

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:astrologer_app/service/apiClient.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:astrologer_app/core/config/theme_config.dart';
import 'package:astrologer_app/features/Settings/components/commonWidget.dart';

// ─── Models ──────────────────────────────────────────────────────────────────

class CommunityUser {
  final String userId;
  final String name;
  final String profileImg;
  final int totalSessions;
  final double totalMinutes;
  final double totalSpent;
  final String lastSession;
  final bool isLoyal;
  bool isFavourite;
  bool isAlwaysOnline;

  CommunityUser({
    required this.userId,
    required this.name,
    required this.profileImg,
    required this.totalSessions,
    required this.totalMinutes,
    required this.totalSpent,
    required this.lastSession,
    required this.isLoyal,
    this.isFavourite = false,
    this.isAlwaysOnline = false,
  });

  factory CommunityUser.fromFollowerJson(Map<String, dynamic> j) =>
      CommunityUser(
        userId        : j['user_id']?.toString()        ?? '',
        name          : j['name']?.toString()           ?? 'Unknown',
        profileImg    : j['profile_img']?.toString()    ?? '',
        totalSessions : (j['total_sessions'] as num?)?.toInt()    ?? 0,
        totalMinutes  : (j['total_minutes']  as num?)?.toDouble() ?? 0,
        totalSpent    : (j['total_spent']    as num?)?.toDouble() ?? 0,
        lastSession   : j['last_session']?.toString()   ?? '',
        isLoyal       : j['is_loyal']  == true,
        isFavourite   : j['is_favourite'] == true,
        isAlwaysOnline: j['is_always_online'] == true,
      );

  factory CommunityUser.fromFavouriteJson(Map<String, dynamic> j) =>
      CommunityUser(
        userId        : j['user_id']?.toString()        ?? '',
        name          : j['name']?.toString()           ?? 'Unknown',
        profileImg    : j['profile_img']?.toString()    ?? '',
        totalSessions : (j['total_sessions'] as num?)?.toInt()    ?? 0,
        totalMinutes  : (j['total_minutes']  as num?)?.toDouble() ?? 0,
        totalSpent    : (j['total_spent']    as num?)?.toDouble() ?? 0,
        lastSession   : j['last_session']?.toString()   ?? '',
        isLoyal       : j['is_loyal']  == true,
        isFavourite   : true,
        isAlwaysOnline: j['is_always_online'] == true,
      );

  factory CommunityUser.fromAlwaysOnlineJson(Map<String, dynamic> j) =>
      CommunityUser(
        userId        : j['user_id']?.toString()        ?? '',
        name          : j['name']?.toString()           ?? 'Unknown',
        profileImg    : j['profile_img']?.toString()    ?? '',
        totalSessions : (j['total_sessions'] as num?)?.toInt()    ?? 0,
        totalMinutes  : (j['total_minutes']  as num?)?.toDouble() ?? 0,
        totalSpent    : (j['total_spent']    as num?)?.toDouble() ?? 0,
        lastSession   : j['last_session']?.toString()   ?? '',
        isLoyal       : true,
        isAlwaysOnline: j['is_always_online'] == true,
      );
}

// ─── API Service ─────────────────────────────────────────────────────────────

class CommunityApiService {
  static const String _base = 'https://admin.astrogurujii.com/astrologer_api';
  static ApiClient _client = ApiClient();

  // ── Followers ──────────────────────────────────────────────────────────────
  static Future<List<CommunityUser>> fetchFollowers({String search = ''}) async {
    final resp = await _client.post(
      'astrologer_api/community_followers', {'search': search},
    );
    final data = jsonDecode(resp.body);
    if (data['result'] == true) {
      return (data['data'] as List)
          .map((e) => CommunityUser.fromFollowerJson(e))
          .toList();
    }
    return [];
  }

  // ── Favourites ─────────────────────────────────────────────────────────────
  static Future<List<CommunityUser>> fetchFavourites({String search = ''}) async {
    final resp = await _client.post(
      'astrologer_api/community_favourites', {'search': search},
    );
    final data = jsonDecode(resp.body);
    if (data['result'] == true) {
      return (data['data'] as List)
          .map((e) => CommunityUser.fromFavouriteJson(e))
          .toList();
    }
    return [];
  }

  static Future<bool?> toggleFavourite(String userId) async {
    final resp = await _client.post(
      'astrologer_api/community_toggle_favourite', {'user_id': userId},
    );
    final data = jsonDecode(resp.body);
    if (data['result'] == true) return data['is_favourite'] as bool?;
    return null;
  }

  // ── Always Online ──────────────────────────────────────────────────────────
  static Future<List<CommunityUser>> fetchAlwaysOnline({
    String search = '',
    String sortBy = 'spent_desc',
  }) async {
    final resp = await _client.post(
      'astrologer_api/community_always_online', {'search': search, 'sort_by': sortBy},
    );
    final data = jsonDecode(resp.body);
    if (data['result'] == true) {
      return (data['data'] as List)
          .map((e) => CommunityUser.fromAlwaysOnlineJson(e))
          .toList();
    }
    return [];
  }

  static Future<bool?> toggleAlwaysOnline(String userId) async {
    final resp = await _client.post(
      'astrologer_api/community_toggle_always_online',
      {'user_id': userId},
    );
    final data = jsonDecode(resp.body);
    if (data['result'] == true) return data['is_enabled'] as bool?;
    return null;
  }
}

// ─── Main Screen ─────────────────────────────────────────────────────────────

class MyCommunityFollowers extends StatefulWidget {
  const MyCommunityFollowers({super.key});

  @override
  State<MyCommunityFollowers> createState() => _MyCommunityFollowersState();
}

class _MyCommunityFollowersState extends State<MyCommunityFollowers> {
  int _tab = 0;

  List<CommunityUser> _followers    = [];
  bool _followersLoading            = true;
  String _followersSearch           = '';
  final _followersSearchCtrl        = TextEditingController();

  List<CommunityUser> _favourites   = [];
  bool _favouritesLoading           = true;
  String _favouritesSearch          = '';
  final _favouritesSearchCtrl       = TextEditingController();

  List<CommunityUser> _alwaysOnline = [];
  bool _aoLoading                   = true;
  String _aoSearch                  = '';
  String _aoSort                    = 'spent_desc';
  final _aoSearchCtrl               = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadFollowers();
    _loadFavourites();
    _loadAlwaysOnline();
  }

  @override
  void dispose() {
    _followersSearchCtrl.dispose();
    _favouritesSearchCtrl.dispose();
    _aoSearchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadFollowers() async {
    setState(() => _followersLoading = true);
    final data = await CommunityApiService.fetchFollowers(search: _followersSearch);
    if (mounted) setState(() { _followers = data; _followersLoading = false; });
  }

  Future<void> _loadFavourites() async {
    setState(() => _favouritesLoading = true);
    final data = await CommunityApiService.fetchFavourites(search: _favouritesSearch);
    if (mounted) setState(() { _favourites = data; _favouritesLoading = false; });
  }

  Future<void> _loadAlwaysOnline() async {
    setState(() => _aoLoading = true);
    final data = await CommunityApiService.fetchAlwaysOnline(
      search: _aoSearch, sortBy: _aoSort,
    );
    if (mounted) setState(() { _alwaysOnline = data; _aoLoading = false; });
  }

  Future<void> _toggleFavourite(CommunityUser user) async {
    final newVal = await CommunityApiService.toggleFavourite(user.userId);
    if (newVal == null || !mounted) return;

    setState(() {
      for (final u in _followers) {
        if (u.userId == user.userId) u.isFavourite = newVal;
      }
      if (newVal) {
        if (!_favourites.any((u) => u.userId == user.userId)) {
          _favourites.insert(0, CommunityUser.fromFollowerJson({
            'user_id'      : user.userId,
            'name'         : user.name,
            'profile_img'  : user.profileImg,
            'total_sessions': user.totalSessions,
            'total_minutes' : user.totalMinutes,
            'total_spent'   : user.totalSpent,
            'last_session'  : user.lastSession,
            'is_loyal'      : user.isLoyal,
            'is_favourite'  : true,
            'is_always_online': user.isAlwaysOnline,
          }));
        }
      } else {
        _favourites.removeWhere((u) => u.userId == user.userId);
      }
    });

    _showSnack(newVal ? '❤️ Added to favourites' : 'Removed from favourites');
  }

  Future<void> _toggleAlwaysOnline(CommunityUser user, bool currentVal) async {
    final newVal = await CommunityApiService.toggleAlwaysOnline(user.userId);
    if (newVal == null || !mounted) return;

    setState(() {
      for (final u in _alwaysOnline) {
        if (u.userId == user.userId) u.isAlwaysOnline = newVal;
      }
      for (final u in _favourites) {
        if (u.userId == user.userId) u.isAlwaysOnline = newVal;
      }
    });

    _showSnack(newVal
        ? '✅ Always-online enabled for ${user.name}'
        : 'Always-online disabled for ${user.name}');
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content : Text(msg),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppTheme.divinPurple,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _showSortSheet() {
    final options = {
      'spent_desc': 'Highest Spent',
      'spent_asc' : 'Lowest Spent',
      'recent'    : 'Most Recent',
      'name_asc'  : 'Name (A–Z)',
    };
    final c = context.colors;
    showModalBottomSheet(
      context: context,
      backgroundColor: c.surface,
      shape  : const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 4),
            child: Container(
              width: 40, height: 4,
              decoration: BoxDecoration(color: c.border, borderRadius: BorderRadius.circular(4)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
            child  : Row(
              children: [
                Container(
                  width: 4, height: 16,
                  decoration: BoxDecoration(color: AppTheme.divinPurple, borderRadius: BorderRadius.circular(2)),
                ),
                const SizedBox(width: 8),
                Text('Sort By',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: c.text)),
              ],
            ),
          ),
          ...options.entries.map((e) => ListTile(
            title   : Text(e.value, style: TextStyle(color: c.text, fontWeight: FontWeight.w600, fontSize: 13.5)),
            trailing: _aoSort == e.key
                ? Icon(Icons.check_circle_rounded, color: AppTheme.divinGolden)
                : null,
            onTap: () {
              Navigator.pop(context);
              setState(() => _aoSort = e.key);
              _loadAlwaysOnline();
            },
          )),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        title: const Text('My Community', style: TextStyle(fontWeight: FontWeight.w800)),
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
      body: Column(
        children: [
          _CommunityTabBar(
            selectedIndex: _tab,
            followerCount: _followers.length,
            favouriteCount: _favourites.length,
            alwaysOnlineCount: _alwaysOnline.length,
            onTabChange: (i) => setState(() => _tab = i),
          ),
          Expanded(child: _buildTabContent(context)),
        ],
      ),
    );
  }

  Widget _buildTabContent(BuildContext context) {
    switch (_tab) {
      case 0: return _FollowersTab(
          users         : _followers,
          loading       : _followersLoading,
          searchCtrl    : _followersSearchCtrl,
          onSearch      : (v) { _followersSearch = v; _loadFollowers(); },
          onToggleFav   : _toggleFavourite,
        );
      case 1: return _FavouritesTab(
          users         : _favourites,
          loading       : _favouritesLoading,
          searchCtrl    : _favouritesSearchCtrl,
          onSearch      : (v) { _favouritesSearch = v; _loadFavourites(); },
          onToggleFav   : _toggleFavourite,
          onToggleAO    : _toggleAlwaysOnline,
        );
      case 2: return _AlwaysOnlineTab(
          users      : _alwaysOnline,
          loading    : _aoLoading,
          searchCtrl : _aoSearchCtrl,
          sortBy     : _aoSort,
          onSearch   : (v) { _aoSearch = v; _loadAlwaysOnline(); },
          onShowSort : _showSortSheet,
          onToggleAO : _toggleAlwaysOnline,
        );
      default: return const SizedBox();
    }
  }
}

// ─── Tab Bar — glassy segmented control with gradient count pills ────────────

class _CommunityTabBar extends StatelessWidget {
  final int    selectedIndex;
  final int    followerCount;
  final int    favouriteCount;
  final int    alwaysOnlineCount;
  final void Function(int) onTabChange;

  const _CommunityTabBar({
    required this.selectedIndex,
    required this.followerCount,
    required this.favouriteCount,
    required this.alwaysOnlineCount,
    required this.onTabChange,
  });

  @override
  Widget build(BuildContext context) {
    final c      = context.colors;
    final isDark = context.isDark;

    final tabs = [
      {'title': 'Followers',     'count': followerCount.toString()},
      {'title': 'Favourites',    'count': favouriteCount.toString()},
      {'title': 'Always Online', 'count': alwaysOnlineCount.toString()},
    ];

    return Container(
      color: c.surface,
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
      child: Row(
        children: List.generate(tabs.length, (index) {
          final isSelected = index == selectedIndex;
          return Expanded(
            child: GestureDetector(
              onTap: () => onTabChange(index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  gradient: isSelected
                      ? const LinearGradient(colors: [AppTheme.divinPurple, Color(0xFF5B2569)])
                      : null,
                  color: isSelected ? null : c.toggleBg,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: isSelected
                      ? [BoxShadow(color: AppTheme.divinPurple.withOpacity(0.30), blurRadius: 10, offset: const Offset(0, 4))]
                      : null,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      tabs[index]['title']!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize  : 11.5,
                        fontWeight: FontWeight.w700,
                        color     : isSelected ? Colors.white : c.subText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                      decoration: BoxDecoration(
                        color: isSelected ? Colors.white.withOpacity(0.22) : AppTheme.divinGolden.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        tabs[index]['count']!,
                        style: TextStyle(
                          fontSize  : 11,
                          fontWeight: FontWeight.w800,
                          color     : isSelected ? Colors.white : AppTheme.divinGolden.withOpacity(isDark ? 1 : 0.85),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ─── Followers Tab ────────────────────────────────────────────────────────────

class _FollowersTab extends StatelessWidget {
  final List<CommunityUser>            users;
  final bool                           loading;
  final TextEditingController          searchCtrl;
  final void Function(String)          onSearch;
  final Future<void> Function(CommunityUser) onToggleFav;

  const _FollowersTab({
    required this.users,
    required this.loading,
    required this.searchCtrl,
    required this.onSearch,
    required this.onToggleFav,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          child  : _SearchBar(ctrl: searchCtrl, onSearch: onSearch),
        ),
        if (loading)
          Expanded(child: Center(child: CircularProgressIndicator(color: AppTheme.divinPurple)))
        else if (users.isEmpty)
          const Expanded(child: _EmptyState(message: 'No followers yet'))
        else
          Expanded(
            child: ListView.builder(
              padding    : const EdgeInsets.all(12),
              itemCount  : users.length,
              itemBuilder: (ctx, i) => _UserCard(
                user        : users[i],
                showFavIcon : true,
                onToggleFav : () => onToggleFav(users[i]),
              ),
            ),
          ),
      ],
    );
  }
}

// ─── Favourites Tab ───────────────────────────────────────────────────────────

class _FavouritesTab extends StatelessWidget {
  final List<CommunityUser>                     users;
  final bool                                    loading;
  final TextEditingController                   searchCtrl;
  final void Function(String)                   onSearch;
  final Future<void> Function(CommunityUser)    onToggleFav;
  final Future<void> Function(CommunityUser, bool) onToggleAO;

  const _FavouritesTab({
    required this.users,
    required this.loading,
    required this.searchCtrl,
    required this.onSearch,
    required this.onToggleFav,
    required this.onToggleAO,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          child  : _SearchBar(ctrl: searchCtrl, onSearch: onSearch),
        ),
        if (loading)
          Expanded(child: Center(child: CircularProgressIndicator(color: AppTheme.divinPurple)))
        else if (users.isEmpty)
          const Expanded(
            child: _EmptyState(
              message: 'No favourites yet.\nTap ❤️ on a follower to add them here.',
            ),
          )
        else
          Expanded(
            child: ListView.builder(
              padding    : const EdgeInsets.all(12),
              itemCount  : users.length,
              itemBuilder: (ctx, i) => _UserCard(
                user          : users[i],
                showFavIcon   : true,
                showAOToggle  : true,
                onToggleFav   : () => onToggleFav(users[i]),
                onToggleAO    : (val) => onToggleAO(users[i], val),
              ),
            ),
          ),
      ],
    );
  }
}

// ─── Always Online Tab ────────────────────────────────────────────────────────

class _AlwaysOnlineTab extends StatelessWidget {
  final List<CommunityUser>                     users;
  final bool                                    loading;
  final TextEditingController                   searchCtrl;
  final String                                  sortBy;
  final void Function(String)                   onSearch;
  final VoidCallback                            onShowSort;
  final Future<void> Function(CommunityUser, bool) onToggleAO;

  const _AlwaysOnlineTab({
    required this.users,
    required this.loading,
    required this.searchCtrl,
    required this.sortBy,
    required this.onSearch,
    required this.onShowSort,
    required this.onToggleAO,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Info banner — gradient card
        Container(
          width  : double.infinity,
          margin : const EdgeInsets.fromLTRB(12, 12, 12, 0),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [AppTheme.divinGolden.withOpacity(0.16), AppTheme.divinPurple.withOpacity(0.14)],
            ),
            border: Border.all(color: AppTheme.divinPurple.withOpacity(0.15)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppTheme.divinMagenta.withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.wifi_rounded, color: AppTheme.divinMagenta, size: 15),
                ),
                const SizedBox(width: 8),
                Text('Always Online',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: c.text)),
              ]),
              const SizedBox(height: 8),
              Text(
                'Loyal customers (spoken ≥ 15 min with you) appear here. '
                'Toggle ON to let them start a session even when you are offline.',
                style: TextStyle(fontSize: 11.5, color: c.subText, height: 1.4),
              ),
            ],
          ),
        ),

        // Search + Sort
        Padding(
          padding: const EdgeInsets.all(12),
          child  : Row(
            children: [
              Expanded(child: _SearchBar(ctrl: searchCtrl, onSearch: onSearch)),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: onShowSort,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [AppTheme.divinPurple, Color(0xFF5B2569)]),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [BoxShadow(color: AppTheme.divinPurple.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 3))],
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.tune_rounded, size: 16, color: Colors.white),
                      SizedBox(width: 5),
                      Text('Sort',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: Colors.white)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        if (loading)
          Expanded(child: Center(child: CircularProgressIndicator(color: AppTheme.divinPurple)))
        else if (users.isEmpty)
          const Expanded(
            child: _EmptyState(
              message:
                  'No loyal customers yet.\nCustomers who have spoken ≥ 15 min with you will appear here.',
            ),
          )
        else
          Expanded(
            child: ListView.builder(
              padding    : const EdgeInsets.symmetric(horizontal: 12),
              itemCount  : users.length,
              itemBuilder: (ctx, i) => _AlwaysOnlineCard(
                user      : users[i],
                onToggleAO: (val) => onToggleAO(users[i], val),
              ),
            ),
          ),
      ],
    );
  }
}

// ─── Reusable Search Bar ──────────────────────────────────────────────────────

class _SearchBar extends StatelessWidget {
  final TextEditingController ctrl;
  final void Function(String) onSearch;

  const _SearchBar({required this.ctrl, required this.onSearch});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return TextField(
      controller: ctrl,
      style     : TextStyle(color: c.text, fontSize: 13.5),
      onChanged : onSearch,
      decoration: InputDecoration(
        hintText       : 'Search by Name',
        hintStyle      : TextStyle(color: c.subText, fontSize: 13.5),
        filled         : true,
        fillColor      : c.toggleBg,
        prefixIcon     : Icon(Icons.search_rounded, color: AppTheme.divinPurple),
        suffixIcon     : ctrl.text.isNotEmpty
            ? IconButton(
                icon    : Icon(Icons.clear_rounded, color: c.subText),
                onPressed: () { ctrl.clear(); onSearch(''); },
              )
            : null,
        contentPadding : const EdgeInsets.symmetric(vertical: 0),
        border         : OutlineInputBorder(
            borderRadius: BorderRadius.circular(24),
            borderSide  : BorderSide.none),
        enabledBorder  : OutlineInputBorder(
            borderRadius: BorderRadius.circular(24),
            borderSide  : BorderSide.none),
        focusedBorder  : OutlineInputBorder(
            borderRadius: BorderRadius.circular(24),
            borderSide  : BorderSide(color: AppTheme.divinGolden, width: 1.6)),
      ),
    );
  }
}

// ─── User Card (Followers & Favourites) ──────────────────────────────────────

class _UserCard extends StatelessWidget {
  final CommunityUser user;
  final bool          showFavIcon;
  final bool          showAOToggle;
  final VoidCallback? onToggleFav;
  final void Function(bool)? onToggleAO;

  const _UserCard({
    required this.user,
    this.showFavIcon  = false,
    this.showAOToggle = false,
    this.onToggleFav,
    this.onToggleAO,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      margin : const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color       : c.surface,
        border      : Border.all(color: c.border),
        boxShadow   : [BoxShadow(color: AppTheme.divinPurple.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header row ──
          Row(
            children: [
              _GradientAvatar(name: user.name, imageUrl: user.profileImg, size: 44),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(user.name,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: c.text)),
                        ),
                        if (user.isLoyal) ...[
                          Container(
                            margin : const EdgeInsets.only(right: 6),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(colors: [AppTheme.divinGolden, Color(0xFFD9871B)]),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text('LOYAL',
                                style: TextStyle(fontSize: 9, color: Colors.white, fontWeight: FontWeight.w800, letterSpacing: 0.3)),
                          ),
                        ],
                        if (showFavIcon)
                          GestureDetector(
                            onTap: onToggleFav,
                            child: _FavHeart(active: user.isFavourite),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text('${user.totalSessions} sessions · ${user.totalMinutes.toStringAsFixed(0)} min',
                        style: TextStyle(fontSize: 11, color: c.subText)),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              _StatBox(context, 'Spent with you', '₹ ${user.totalSpent.toStringAsFixed(0)}', highlight: true),
              const SizedBox(width: 8),
              _StatBox(context, 'Last Session',
                  user.lastSession.length >= 10
                      ? user.lastSession.substring(0, 10)
                      : user.lastSession.isEmpty ? '—' : user.lastSession),
              const SizedBox(width: 8),
              _StatBox(context, 'Sessions', user.totalSessions.toString()),
            ],
          ),

          if (showAOToggle) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: c.toggleBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Always Online',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: c.text)),
                      Text('Allow offline session requests',
                          style: TextStyle(fontSize: 10, color: c.subText)),
                    ],
                  ),
                  user.isLoyal
                      ? Switch(
                          value     : user.isAlwaysOnline,
                          onChanged : onToggleAO,
                          activeColor: Colors.white,
                          activeTrackColor: AppTheme.divinPurple,
                        )
                      : Tooltip(
                          message: 'Only loyal customers (≥ 15 min) can be granted this',
                          child   : Switch(
                            value    : false,
                            onChanged: null,
                          ),
                        ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _StatBox(BuildContext context, String label, String value, {bool highlight = false}) {
    final c = context.colors;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
        decoration: BoxDecoration(
          color       : highlight ? AppTheme.divinPurple.withOpacity(0.08) : c.toggleBg,
          borderRadius: BorderRadius.circular(10),
          border: highlight ? Border.all(color: AppTheme.divinPurple.withOpacity(0.2)) : null,
        ),
        child: Column(
          children: [
            Text(label,
                style    : TextStyle(fontSize: 9.5, color: c.subText, fontWeight: FontWeight.w500),
                textAlign: TextAlign.center),
            const SizedBox(height: 3),
            Text(value,
                style    : TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize  : 12.5,
                    color     : highlight ? AppTheme.divinPurple : c.text),
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

// ─── Always Online Card ───────────────────────────────────────────────────────

class _AlwaysOnlineCard extends StatelessWidget {
  final CommunityUser               user;
  final void Function(bool)         onToggleAO;

  const _AlwaysOnlineCard({
    required this.user,
    required this.onToggleAO,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      margin : const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color       : c.surface,
        border      : Border.all(color: c.border),
        boxShadow   : [BoxShadow(color: AppTheme.divinPurple.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Row(
        children: [
          _GradientAvatar(name: user.name, imageUrl: user.profileImg, size: 48),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user.name,
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: c.text)),
                const SizedBox(height: 3),
                Text('Spent — ₹ ${user.totalSpent.toStringAsFixed(0)}',
                    style: TextStyle(color: AppTheme.divinPurple, fontSize: 12, fontWeight: FontWeight.w600)),
                Text(
                  'Last session — ${user.lastSession.length >= 10 ? user.lastSession.substring(0, 10) : (user.lastSession.isEmpty ? "—" : user.lastSession)}',
                  style: TextStyle(fontSize: 11, color: c.subText),
                ),
              ],
            ),
          ),
          Switch(
            value      : user.isAlwaysOnline,
            onChanged  : onToggleAO,
            activeColor: Colors.white,
            activeTrackColor: AppTheme.divinPurple,
          ),
        ],
      ),
    );
  }
}

// ─── Shared premium widgets ───────────────────────────────────────────────────

class _GradientAvatar extends StatelessWidget {
  final String name;
  final String imageUrl;
  final double size;
  const _GradientAvatar({required this.name, required this.imageUrl, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size, height: size,
      padding: const EdgeInsets.all(1.6),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [AppTheme.divinGolden, AppTheme.divinPurple],
        ),
      ),
      child: ClipOval(
        child: Container(
          color: Colors.white,
          child: imageUrl.isNotEmpty
              ? Image.network(
                  imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _initial(),
                )
              : _initial(),
        ),
      ),
    );
  }

  Widget _initial() => Center(
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : '?',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: size * 0.38, color: AppTheme.divinPurple),
        ),
      );
}

class _FavHeart extends StatelessWidget {
  final bool active;
  const _FavHeart({required this.active});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: Icon(
        active ? Icons.favorite_rounded : Icons.favorite_border_rounded,
        color: active ? AppTheme.divinMagenta : Theme.of(context).extension<AppColors>()!.subText,
        size: 20,
        shadows: active
            ? [Shadow(color: AppTheme.divinMagenta.withOpacity(0.5), blurRadius: 8)]
            : null,
      ),
    );
  }
}

// ─── Empty State ─────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  final String message;
  const _EmptyState({required this.message});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child  : Column(
          mainAxisSize: MainAxisSize.min,
          children    : [
            Container(
              width: 84, height: 84,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [AppTheme.divinGolden.withOpacity(0.16), AppTheme.divinPurple.withOpacity(0.16)],
                ),
              ),
              child: Icon(Icons.people_outline_rounded, size: 38, color: AppTheme.divinPurple),
            ),
            const SizedBox(height: 16),
            Text(message,
                textAlign: TextAlign.center,
                style    : TextStyle(color: c.subText, fontSize: 13, height: 1.4)),
          ],
        ),
      ),
    );
  }
}