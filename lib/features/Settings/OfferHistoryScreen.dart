// lib/features/Settings/OfferHistoryScreen.dart

import 'package:astrologer_app/core/config/theme_config.dart';
import 'package:astrologer_app/features/Settings/components/commonWidget.dart';
import 'package:flutter/material.dart';

PreferredSizeWidget _divinAppBar(String title) {
  return AppBar(
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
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
  );
}

class OffersHistoryScreen extends StatelessWidget {
  const OffersHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.bg,
      appBar: _divinAppBar('Offers'),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          offersInfo(context),
          offersTabBar(context),
          offerFilterChips(context),
          Expanded(
            child: ListView.builder(
              padding   : const EdgeInsets.all(12),
              itemCount : 4,
              itemBuilder: (ctx, i) => historyOfferCard(ctx, i == 0),
            ),
          ),
        ],
      ),
    );
  }
}

class AlwaysOnlineScreen extends StatefulWidget {
  const AlwaysOnlineScreen({super.key});

  @override
  State<AlwaysOnlineScreen> createState() => _AlwaysOnlineScreenState();
}

class _AlwaysOnlineScreenState extends State<AlwaysOnlineScreen> {
  int selectedCommunityTab = 2;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.bg,
      appBar: _divinAppBar('My Community'),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          communityTabs(
            context,
            selectedIndex: selectedCommunityTab,
            onTabChange  : (index) {
              setState(() => selectedCommunityTab = index);
            },
          ),
          Expanded(
            child: ListView.builder(
              padding   : const EdgeInsets.all(12),
              itemCount : 4,
              itemBuilder: (ctx, __) => alwaysOnlineCard(ctx),
            ),
          ),
        ],
      ),
    );
  }
}