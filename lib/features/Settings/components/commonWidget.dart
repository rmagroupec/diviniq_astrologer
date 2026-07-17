// lib/features/Settings/components/commonWidget.dart
// ── DivinIQ theme + premium visual pass ───────────────────────────────────────
// ── BuildContext added to every function that needs theme access ───────────────

import 'package:astrologer_app/core/config/theme_config.dart';
import 'package:flutter/material.dart';

// ─────────────────────────────────────────────────────────────────
// APP BAR — gradient purple, replaces the flat yellow bar
// ─────────────────────────────────────────────────────────────────
PreferredSizeWidget yellowAppBar(String title) {
  return AppBar(
    elevation: 0,
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
    backgroundColor: AppTheme.divinPurple,
    foregroundColor: Colors.white,
    flexibleSpace: Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [AppTheme.divinPurple, Color(0xFF5B2569)],
        ),
      ),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────
// OFFERS INFO — gradient-tinted banner
// ─────────────────────────────────────────────────────────────────
Widget offersInfo(BuildContext context) {
  final c = context.colors;
  return Container(
    margin: const EdgeInsets.all(12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(14),
      gradient: LinearGradient(
        colors: [AppTheme.divinGolden.withOpacity(0.14), AppTheme.divinPurple.withOpacity(0.12)],
      ),
      border: Border.all(color: AppTheme.divinPurple.withOpacity(0.15)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_rounded, size: 15, color: AppTheme.divinPurple),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Loyal - Customers who have spoken with you for more than 15 min '
            '(including both call and chat)',
            style: TextStyle(fontSize: 11, color: c.text, fontWeight: FontWeight.w500, height: 1.4),
          ),
        ),
      ],
    ),
  );
}

// ─────────────────────────────────────────────────────────────────
// OFFERS TAB BAR — gradient pill selector
// ─────────────────────────────────────────────────────────────────
Widget offersTabBar(BuildContext context) {
  final c = context.colors;
  return Container(
    margin: const EdgeInsets.symmetric(horizontal: 12),
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: c.toggleBg,
      borderRadius: BorderRadius.circular(14),
    ),
    child: TabBar(
      dividerColor: Colors.transparent,
      indicatorSize: TabBarIndicatorSize.tab,
      indicator: BoxDecoration(
        borderRadius: BorderRadius.circular(11),
        gradient: const LinearGradient(colors: [AppTheme.divinPurple, Color(0xFF5B2569)]),
        boxShadow: [BoxShadow(color: AppTheme.divinPurple.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 3))],
      ),
      labelColor: Colors.white,
      unselectedLabelColor: c.subText,
      labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
      unselectedLabelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      tabs: const [
        Tab(text: 'ALL OFFERS'),
        Tab(text: 'HISTORY'),
      ],
    ),
  );
}

// ─────────────────────────────────────────────────────────────────
// OFFER FILTER CHIPS — gradient when selected (first chip shown active
// by default here since the original had no selection state passed in)
// ─────────────────────────────────────────────────────────────────
Widget offerFilterChips(BuildContext context) {
  final c = context.colors;
  final chips = ['All', '50% Off', '20% Off', '75% Off'];
  return Padding(
    padding: const EdgeInsets.all(12),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: chips.asMap().entries.map((entry) {
          final isFirst = entry.key == 0;
          return Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              gradient: isFirst
                  ? const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinPurple])
                  : null,
              color: isFirst ? null : c.surface,
              border: Border.all(color: isFirst ? Colors.transparent : c.border),
              borderRadius: BorderRadius.circular(20),
              boxShadow: isFirst
                  ? [BoxShadow(color: AppTheme.divinPurple.withOpacity(0.25), blurRadius: 8, offset: const Offset(0, 3))]
                  : null,
            ),
            child: Text(
              entry.value,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: isFirst ? FontWeight.w800 : FontWeight.w500,
                color: isFirst ? Colors.white : c.text,
              ),
            ),
          );
        }).toList(),
      ),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────
// TIME BOX
// ─────────────────────────────────────────────────────────────────
Widget timeBox(BuildContext context, String title, String value) {
  final c = context.colors;
  return Expanded(
    child: Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: c.toggleBg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontSize: 10, color: c.subText)),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.text)),
        ],
      ),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────
// ALWAYS ONLINE CARD — gradient avatar + gradient switch
// ─────────────────────────────────────────────────────────────────
Widget alwaysOnlineCard(BuildContext context) {
  final c = context.colors;
  return Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      color: c.surface,
      border: Border.all(color: c.border),
      boxShadow: [BoxShadow(color: AppTheme.divinPurple.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
    ),
    child: Row(
      children: [
        _initialsAvatar('Sakshi', 48),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Sakshi (98997378)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: c.text)),
              const SizedBox(height: 4),
              Text('Spent — ₹340', style: TextStyle(color: AppTheme.divinPurple, fontSize: 12, fontWeight: FontWeight.w600)),
              Text('Last session — 22 Oct 2025, 04:47 PM', style: TextStyle(fontSize: 11, color: c.subText)),
            ],
          ),
        ),
        Switch(
          value: false,
          onChanged: (_) {},
          activeColor: Colors.white,
          activeTrackColor: AppTheme.divinPurple,
        ),
      ],
    ),
  );
}

// ─────────────────────────────────────────────────────────────────
// SEARCH FIELD — pill style, gold focus ring
// ─────────────────────────────────────────────────────────────────
Widget searchField(BuildContext context) {
  final c = context.colors;
  return TextField(
    style: TextStyle(color: c.text, fontSize: 13.5),
    decoration: InputDecoration(
      hintText: 'Search by Name',
      hintStyle: TextStyle(color: c.subText, fontSize: 13.5),
      filled: true,
      fillColor: c.toggleBg,
      prefixIcon: Icon(Icons.search_rounded, color: AppTheme.divinPurple),
      contentPadding: const EdgeInsets.symmetric(vertical: 0),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: BorderSide(color: AppTheme.divinGolden, width: 1.6),
      ),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────
// INFO BOX
// ─────────────────────────────────────────────────────────────────
Widget infoBox(BuildContext context, String title, String value) {
  final c = context.colors;
  return Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
      decoration: BoxDecoration(
        color: c.toggleBg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(title, style: TextStyle(fontSize: 9.5, color: c.subText, fontWeight: FontWeight.w500), textAlign: TextAlign.center),
          const SizedBox(height: 3),
          Text(value, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: c.text), textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────
// COMMUNITY TABS — gradient pill segmented control
// ─────────────────────────────────────────────────────────────────
Widget communityTabs(
  BuildContext context, {
  required int selectedIndex,
  required Function(int) onTabChange,
}) {
  final c = context.colors;
  final isDark = context.isDark;

  final tabs = [
    {'title': 'Followers', 'count': '840'},
    {'title': 'Favourites', 'count': '10'},
    {'title': 'Always Online', 'count': '10'},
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
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: isSelected ? Colors.white : c.subText,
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
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: isSelected ? Colors.white : AppTheme.divinGolden.withOpacity(isDark ? 1 : 0.85),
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

// ─────────────────────────────────────────────────────────────────
// HISTORY OFFER CARD — gradient accent strip + gradient status pill
// ─────────────────────────────────────────────────────────────────
Widget historyOfferCard(BuildContext context, bool inProgress) {
  final c = context.colors;
  return Container(
    margin: const EdgeInsets.only(bottom: 12),
    decoration: BoxDecoration(
      color: c.surface,
      border: Border.all(color: c.border),
      borderRadius: BorderRadius.circular(16),
      boxShadow: [BoxShadow(color: AppTheme.divinPurple.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 4,
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            gradient: LinearGradient(
              colors: inProgress
                  ? [AppTheme.divinMagenta, AppTheme.divinPurple]
                  : [const Color(0xFF2E9E5B), const Color(0xFF1F7A44)],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('50% off', style: TextStyle(color: AppTheme.divinMagenta, fontWeight: FontWeight.w800, fontSize: 14)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: inProgress
                            ? [AppTheme.divinMagenta, AppTheme.divinPurple]
                            : [const Color(0xFF2E9E5B), const Color(0xFF1F7A44)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      inProgress ? 'In Progress' : 'Completed',
                      style: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  timeBox(context, 'Start Time', '02 Oct 25, 12:34 AM'),
                  const SizedBox(width: 8),
                  timeBox(context, 'End Time', 'Currently active'),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

// ─────────────────────────────────────────────────────────────────
// COMMUNITY USER CARD — gradient avatar, glowing heart, gradient CTA
// ─────────────────────────────────────────────────────────────────
Widget communityUserCard(BuildContext context) {
  final c = context.colors;
  return Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      color: c.surface,
      border: Border.all(color: c.border),
      boxShadow: [BoxShadow(color: AppTheme.divinPurple.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _initialsAvatar('Dhan Singh', 44),
            const SizedBox(width: 11),
            Expanded(
              child: Text('Dhan Singh (817381387)',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: c.text)),
            ),
            Icon(
              Icons.favorite_rounded,
              color: AppTheme.divinMagenta,
              size: 20,
              shadows: [Shadow(color: AppTheme.divinMagenta.withOpacity(0.5), blurRadius: 8)],
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            infoBox(context, 'Spent with you', '₹ 4,930'),
            const SizedBox(width: 8),
            infoBox(context, 'Last Session', '01 Oct, 25'),
            const SizedBox(width: 8),
            infoBox(context, 'Remedies', '0'),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () {},
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.divinPurple,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            ),
            child: const Text('Assistant Chat', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          ),
        ),
      ],
    ),
  );
}

// ─────────────────────────────────────────────────────────────────
// ALWAYS ONLINE INFO BANNER — gradient card
// ─────────────────────────────────────────────────────────────────
Widget alwaysOnlineInfo(BuildContext context) {
  final c = context.colors;
  return Container(
    width: double.infinity,
    margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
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
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: AppTheme.divinMagenta.withOpacity(0.15), shape: BoxShape.circle),
              child: Icon(Icons.wifi_rounded, color: AppTheme.divinMagenta, size: 15),
            ),
            const SizedBox(width: 8),
            Text('Always Online', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: c.text)),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'This feature allows selected users to start a session with you '
          'even when you are offline. Use it to stay connected with your '
          'important users.',
          style: TextStyle(fontSize: 11.5, color: c.subText, height: 1.4),
        ),
      ],
    ),
  );
}

// ─────────────────────────────────────────────────────────────────
// SEARCH AND SORT — gradient sort button
// ─────────────────────────────────────────────────────────────────
Widget searchAndSort(BuildContext context) {
  return Padding(
    padding: const EdgeInsets.all(12),
    child: Row(
      children: [
        Expanded(child: searchField(context)),
        const SizedBox(width: 8),
        Container(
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
              Text('Sort', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: Colors.white)),
            ],
          ),
        ),
      ],
    ),
  );
}

// ─────────────────────────────────────────────────────────────────
// SHARED HELPER — gradient-ring initials avatar (no image source
// available in this file's cards, so always renders initials)
// ─────────────────────────────────────────────────────────────────
Widget _initialsAvatar(String name, double size) {
  return Container(
    width: size,
    height: size,
    padding: const EdgeInsets.all(1.6),
    decoration: const BoxDecoration(
      shape: BoxShape.circle,
      gradient: LinearGradient(
        begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [AppTheme.divinGolden, AppTheme.divinPurple],
      ),
    ),
    child: ClipOval(
      child: Container(
        color: Colors.white,
        child: Center(
          child: Text(
            name.isNotEmpty ? name[0].toUpperCase() : '?',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: size * 0.38, color: AppTheme.divinPurple),
          ),
        ),
      ),
    ),
  );
}