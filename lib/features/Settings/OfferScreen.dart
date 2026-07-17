// lib/features/offers/OffersScreen.dart
// ── DivinIQ theme + premium visual pass ───────────────────────────────────────

import 'package:astrologer_app/core/config/theme_config.dart';
import 'package:astrologer_app/core/utils/size_config.dart';
import 'package:astrologer_app/core/widgets/CustomSwitchButton.dart';
import 'package:astrologer_app/model/OfferListModel.dart';
import 'package:astrologer_app/service/liveService.dart';
import 'package:flutter/material.dart';

class OffersScreen extends StatefulWidget {
  const OffersScreen({super.key});

  @override
  State<OffersScreen> createState() => _OffersScreenState();
}

class _OffersScreenState extends State<OffersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  bool            isLoading = true;
  List<OfferItem> offers    = [];
  String          _filter   = 'All';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _fetchOffers();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchOffers() async {
    setState(() => isLoading = true);
    try {
      final response = await Liveservice().GetOfferList();
      setState(() {
        offers    = response.results;
        isLoading = false;
      });
    } catch (e) {
      debugPrint('❌ OfferList error: $e');
      setState(() => isLoading = false);
    }
  }

  List<OfferItem> get _filteredOffers {
    if (_filter == 'All') return offers;
    return offers.where((o) => o.title.toLowerCase().contains(
          _filter.toLowerCase().replaceAll(' off', '').trim(),
        )).toList();
  }

  List<String> get _chips {
    final Set<String> extras = {};
    for (final o in offers) {
      if (o.title.isNotEmpty) extras.add(o.title);
    }
    return ['All', ...extras];
  }

  @override
  Widget build(BuildContext context) {
    final c      = context.colors;
    final isDark = context.isDark;

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        elevation: 0,
        title: const Text('Offers', style: TextStyle(fontWeight: FontWeight.w800)),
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
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          // ── Info banner ────────────────────────────────────────────
          Container(
            margin: EdgeInsets.all(FigmaSize.w(12)),
            padding: EdgeInsets.all(FigmaSize.w(12)),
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
                Icon(Icons.info_rounded, size: FigmaSize.w(15), color: AppTheme.divinPurple),
                SizedBox(width: FigmaSize.w(8)),
                Expanded(
                  child: Text(
                    'Loyal - Customers who have spoken with you for more than 15 min '
                    '(including both call and chat)',
                    style: TextStyle(
                      fontSize  : FigmaSize.w(11),
                      color     : c.text,
                      fontWeight: FontWeight.w500,
                      height    : 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Tabs — gradient pill selector ─────────────────────────
          Container(
            margin: EdgeInsets.symmetric(horizontal: FigmaSize.w(12)),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: c.toggleBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: TabBar(
              controller  : _tabController,
              dividerColor: Colors.transparent,
              indicatorSize: TabBarIndicatorSize.tab,
              indicator: BoxDecoration(
                borderRadius: BorderRadius.circular(11),
                gradient: const LinearGradient(colors: [AppTheme.divinPurple, Color(0xFF5B2569)]),
                boxShadow: [BoxShadow(color: AppTheme.divinPurple.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 3))],
              ),
              labelColor          : Colors.white,
              unselectedLabelColor: c.subText,
              labelStyle: TextStyle(fontSize: FigmaSize.w(12), fontWeight: FontWeight.w800),
              unselectedLabelStyle: TextStyle(fontSize: FigmaSize.w(12), fontWeight: FontWeight.w600),
              tabs: const [
                Tab(text: 'ALL OFFERS'),
                Tab(text: 'HISTORY'),
              ],
            ),
          ),

          // ── Filter chips ───────────────────────────────────────────
          if (!isLoading && offers.isNotEmpty)
            Padding(
              padding: EdgeInsets.all(FigmaSize.w(12)),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _chips
                      .map((chip) => _Chip(
                            label   : chip,
                            selected: _filter == chip,
                            onTap   : () => setState(() => _filter = chip),
                            c       : c,
                          ))
                      .toList(),
                ),
              ),
            ),

          // ── Tab views ──────────────────────────────────────────────
          Expanded(
            child: isLoading
                ? Center(child: CircularProgressIndicator(color: AppTheme.divinPurple))
                : TabBarView(
                    controller: _tabController,
                    children: [
                      _AllOffersTab(offers: _filteredOffers, c: c, isDark: isDark),
                      _HistoryTab(offers: offers, c: c, isDark: isDark),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// ALL OFFERS TAB
// ─────────────────────────────────────────────────────────────────
class _AllOffersTab extends StatelessWidget {
  final List<OfferItem> offers;
  final AppColors       c;
  final bool            isDark;
  const _AllOffersTab({required this.offers, required this.c, required this.isDark});

  @override
  Widget build(BuildContext context) {
    if (offers.isEmpty) {
      return Center(
        child: Text('No offers available', style: TextStyle(color: c.subText)),
      );
    }
    return ListView.builder(
      padding   : EdgeInsets.all(FigmaSize.w(12)),
      itemCount : offers.length,
      itemBuilder: (_, i) => _OfferCard(offer: offers[i], c: c, isDark: isDark),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// HISTORY TAB
// ─────────────────────────────────────────────────────────────────
class _HistoryTab extends StatelessWidget {
  final List<OfferItem> offers;
  final AppColors       c;
  final bool            isDark;
  const _HistoryTab({required this.offers, required this.c, required this.isDark});

  @override
  Widget build(BuildContext context) {
    if (offers.isEmpty) {
      return Center(
        child: Text('No history yet', style: TextStyle(color: c.subText)),
      );
    }
    return ListView.builder(
      padding   : EdgeInsets.all(FigmaSize.w(12)),
      itemCount : offers.length,
      itemBuilder: (_, i) => _HistoryCard(offer: offers[i], c: c, isDark: isDark),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// OFFER CARD
// ─────────────────────────────────────────────────────────────────
class _OfferCard extends StatefulWidget {
  final OfferItem offer;
  final AppColors c;
  final bool      isDark;
  const _OfferCard({required this.offer, required this.c, required this.isDark});

  @override
  State<_OfferCard> createState() => _OfferCardState();
}

class _OfferCardState extends State<_OfferCard> {
  bool _active = false;

  @override
  void initState() {
    super.initState();
    _active = widget.offer.status == 'Active';
  }

  @override
  Widget build(BuildContext context) {
    final c      = widget.c;
    final isDark = widget.isDark;

    return Container(
      margin: EdgeInsets.only(bottom: FigmaSize.h(12)),
      decoration: BoxDecoration(
        color       : c.surface,
        border      : Border.all(color: _active ? AppTheme.divinPurple.withOpacity(0.3) : c.border, width: _active ? 1.3 : 1),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppTheme.divinPurple.withOpacity(_active ? 0.08 : 0.04),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top accent strip
          Container(
            height: 4,
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              gradient: LinearGradient(
                colors: _active
                    ? [AppTheme.divinGolden, AppTheme.divinPurple]
                    : [Colors.grey.shade400, Colors.grey.shade500],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(FigmaSize.w(12)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        widget.offer.title.isNotEmpty ? widget.offer.title : 'Offer',
                        style: TextStyle(
                          color     : AppTheme.divinMagenta,
                          fontSize  : FigmaSize.w(14.5),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        CustomToggleSwitch(
                          value    : _active,
                          onChanged: (val) => setState(() => _active = val),
                        ),
                        SizedBox(width: FigmaSize.w(6)),
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: FigmaSize.w(8), vertical: FigmaSize.h(3)),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: _active
                                  ? [const Color(0xFF2E9E5B), const Color(0xFF1F7A44)]
                                  : [Colors.grey.shade400, Colors.grey.shade500],
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _active ? 'Active' : 'Inactive',
                            style: TextStyle(fontSize: FigmaSize.w(10), color: Colors.white, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                SizedBox(height: FigmaSize.h(10)),

                _PriceBlock(title: 'Chat', price: widget.offer.chatPrice, icon: Icons.chat_bubble_rounded, c: c, isDark: isDark),
                SizedBox(height: FigmaSize.h(8)),
                _PriceBlock(title: 'Voice Call', price: widget.offer.audioPrice, icon: Icons.call_rounded, c: c, isDark: isDark),
                SizedBox(height: FigmaSize.h(8)),
                _PriceBlock(title: 'Video Call', price: widget.offer.videoPrice, icon: Icons.videocam_rounded, c: c, isDark: isDark),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// PRICE BLOCK
// ─────────────────────────────────────────────────────────────────
class _PriceBlock extends StatelessWidget {
  final String   title;
  final String   price;
  final IconData icon;
  final AppColors c;
  final bool      isDark;

  const _PriceBlock({
    required this.title,
    required this.price,
    required this.icon,
    required this.c,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final double priceVal = double.tryParse(price) ?? 0;

    return Container(
      padding: EdgeInsets.all(FigmaSize.w(11)),
      decoration: BoxDecoration(
        color       : c.toggleBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppTheme.divinPurple.withOpacity(0.12),
                    ),
                    child: Icon(icon, size: FigmaSize.w(12), color: AppTheme.divinPurple),
                  ),
                  SizedBox(width: FigmaSize.w(7)),
                  Text(
                    title,
                    style: TextStyle(fontSize: FigmaSize.w(11.5), fontWeight: FontWeight.w700, color: c.text),
                  ),
                ],
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: FigmaSize.w(8), vertical: FigmaSize.h(3)),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF2E9E5B), Color(0xFF1F7A44)]),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '₹ $price / min',
                  style: const TextStyle(fontSize: 10.5, color: Colors.white, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),

          SizedBox(height: FigmaSize.h(8)),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _PriceBox(label: 'You Share', value: '₹ ${(priceVal * 0.5).toStringAsFixed(1)}', c: c, isDark: isDark),
              _PriceBox(label: 'At Share', value: '₹ ${(priceVal * 0.5).toStringAsFixed(1)}', c: c, isDark: isDark),
              _PriceBox(label: 'Customer pays', value: '₹ $price', c: c, isDark: isDark),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// PRICE BOX
// ─────────────────────────────────────────────────────────────────
class _PriceBox extends StatelessWidget {
  final String   label;
  final String   value;
  final AppColors c;
  final bool      isDark;

  const _PriceBox({
    required this.label,
    required this.value,
    required this.c,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width  : FigmaSize.w(90),
      padding: EdgeInsets.all(FigmaSize.w(7)),
      decoration: BoxDecoration(
        color       : c.surface,
        borderRadius: BorderRadius.circular(9),
        border      : Border.all(color: c.border),
      ),
      child: Column(
        children: [
          Text(label, style: TextStyle(fontSize: FigmaSize.w(10), color: c.subText)),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(fontSize: FigmaSize.w(12), fontWeight: FontWeight.w700, color: AppTheme.divinPurple),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// HISTORY CARD
// ─────────────────────────────────────────────────────────────────
class _HistoryCard extends StatelessWidget {
  final OfferItem offer;
  final AppColors c;
  final bool      isDark;

  const _HistoryCard({
    required this.offer,
    required this.c,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final completed = offer.status == 'Active';

    return Container(
      margin: EdgeInsets.only(bottom: FigmaSize.h(12)),
      padding: EdgeInsets.all(FigmaSize.w(12)),
      decoration: BoxDecoration(
        color       : c.surface,
        border      : Border.all(color: c.border),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: AppTheme.divinPurple.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  offer.title.isNotEmpty ? offer.title : 'Offer',
                  style: TextStyle(color: AppTheme.divinMagenta, fontSize: FigmaSize.w(14), fontWeight: FontWeight.w800),
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: FigmaSize.w(10), vertical: FigmaSize.h(4)),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: completed
                        ? [const Color(0xFF2E9E5B), const Color(0xFF1F7A44)]
                        : [AppTheme.divinOrange, AppTheme.divinGolden],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  offer.status,
                  style: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),

          SizedBox(height: FigmaSize.h(10)),

          Row(
            children: [
              _TimeBox(title: 'Created', value: offer.createdDate, c: c, isDark: isDark),
              SizedBox(width: FigmaSize.w(8)),
              _TimeBox(title: 'Updated', value: offer.updatedAt.isNotEmpty ? offer.updatedAt : '—', c: c, isDark: isDark),
            ],
          ),

          SizedBox(height: FigmaSize.h(10)),

          Container(
            padding: EdgeInsets.symmetric(vertical: FigmaSize.h(8)),
            decoration: BoxDecoration(
              color: c.toggleBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _MiniPriceTag(label: 'Chat', value: '₹ ${offer.chatPrice}', c: c),
                _MiniPriceTag(label: 'Voice', value: '₹ ${offer.audioPrice}', c: c),
                _MiniPriceTag(label: 'Video', value: '₹ ${offer.videoPrice}', c: c),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// TIME BOX
// ─────────────────────────────────────────────────────────────────
class _TimeBox extends StatelessWidget {
  final String   title;
  final String   value;
  final AppColors c;
  final bool      isDark;

  const _TimeBox({
    required this.title,
    required this.value,
    required this.c,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.all(FigmaSize.w(10)),
        decoration: BoxDecoration(
          color       : c.toggleBg,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(fontSize: FigmaSize.w(10), color: c.subText)),
            const SizedBox(height: 4),
            Text(value, style: TextStyle(fontSize: FigmaSize.w(11), fontWeight: FontWeight.w700, color: c.text)),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// MINI PRICE TAG
// ─────────────────────────────────────────────────────────────────
class _MiniPriceTag extends StatelessWidget {
  final String   label;
  final String   value;
  final AppColors c;

  const _MiniPriceTag({
    required this.label,
    required this.value,
    required this.c,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: TextStyle(fontSize: FigmaSize.w(10), color: c.subText)),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(fontSize: FigmaSize.w(12), fontWeight: FontWeight.w800, color: AppTheme.divinPurple)),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// FILTER CHIP
// ─────────────────────────────────────────────────────────────────
class _Chip extends StatelessWidget {
  final String       label;
  final bool         selected;
  final VoidCallback onTap;
  final AppColors    c;

  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.c,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: EdgeInsets.only(right: FigmaSize.w(8)),
        padding: EdgeInsets.symmetric(horizontal: FigmaSize.w(14), vertical: FigmaSize.h(7)),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinPurple])
              : null,
          color: selected ? null : c.surface,
          border: Border.all(color: selected ? Colors.transparent : c.border),
          borderRadius: BorderRadius.circular(20),
          boxShadow: selected
              ? [BoxShadow(color: AppTheme.divinPurple.withOpacity(0.25), blurRadius: 8, offset: const Offset(0, 3))]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize  : FigmaSize.w(11.5),
            fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
            color     : selected ? Colors.white : c.text,
          ),
        ),
      ),
    );
  }
}