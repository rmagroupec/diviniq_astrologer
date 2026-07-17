import 'dart:convert';
import 'package:astrologer_app/features/Settings/components/notificationDetailModel.dart';
import 'package:astrologer_app/model/NotificationModel.dart';
import 'package:flutter/material.dart';
import 'package:astrologer_app/core/config/theme_config.dart';
import 'package:astrologer_app/service/apiService.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  bool isLoading = true;
  List<AstroNotification> list = [];

  @override
  void initState() {
    super.initState();
    fetchNotifications();
  }

  Future<void> fetchNotifications() async {
    setState(() => isLoading = true);

    try {
      final res = await ApiService().AstrologerNotificatinList();
      setState(() {
        list = res.notifications;
      });
    } catch (_) {
      list = [];
    }

    setState(() => isLoading = false);
  }

  int get _unreadCount => list.where((n) => !n.isRead).length;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.bg,
      body: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverAppBar(
            pinned: true,
            elevation: 0,
            backgroundColor: AppTheme.divinPurple,
            expandedHeight: 108,
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsets.only(left: 20, bottom: 16),
              title: const Text(
                'Notifications',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 19,
                  letterSpacing: 0.2,
                ),
              ),
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppTheme.divinPurple, Color(0xFF5B2569)],
                  ),
                ),
                child: Align(
                  alignment: Alignment.bottomRight,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 18, bottom: 14),
                    child: !isLoading && _unreadCount > 0
                        ? Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.16),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.white.withOpacity(0.25)),
                            ),
                            child: Text(
                              '$_unreadCount new',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          ),
          if (isLoading)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, __) => _shimmerTile(c),
                  childCount: 6,
                ),
              ),
            )
          else if (list.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _emptyState(c),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, i) => _notificationTile(list[i], c),
                  childCount: list.length,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _shimmerTile(AppColors c) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(shape: BoxShape.circle, color: c.toggleBg),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(height: 12, width: 140, color: c.toggleBg),
                const SizedBox(height: 8),
                Container(height: 10, width: 200, color: c.toggleBg),
                const SizedBox(height: 6),
                Container(height: 10, width: 90, color: c.toggleBg),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState(AppColors c) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppTheme.divinGolden.withOpacity(0.18),
                  AppTheme.divinPurple.withOpacity(0.18),
                ],
              ),
            ),
            child: const Icon(
              Icons.notifications_none_rounded,
              size: 38,
              color: AppTheme.divinPurple,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            "You're all caught up",
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: c.text,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            "New notifications will show up here.",
            style: TextStyle(fontSize: 12.5, color: c.subText),
          ),
        ],
      ),
    );
  }

  Widget _notificationTile(AstroNotification n, AppColors c) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppTheme.divinPurple.withOpacity(n.isRead ? 0.04 : 0.10),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: c.surface,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              builder: (_) => NotificationDetailModal(notification: n),
            );
          },
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            decoration: BoxDecoration(
              color: n.isRead ? c.surface : AppTheme.divinPurple.withOpacity(0.06),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: n.isRead ? c.border : AppTheme.divinPurple.withOpacity(0.22),
                width: n.isRead ? 1 : 1.3,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Gradient icon badge
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppTheme.divinGolden.withOpacity(0.9),
                        AppTheme.divinPurple,
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.divinPurple.withOpacity(0.25),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.notifications_rounded,
                    color: Colors.white,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              n.title,
                              style: TextStyle(
                                fontWeight: n.isRead ? FontWeight.w600 : FontWeight.w800,
                                fontSize: 13.5,
                                color: c.text,
                                letterSpacing: 0.1,
                              ),
                            ),
                          ),
                          if (!n.isRead) ...[
                            const SizedBox(width: 8),
                            _GlowDot(),
                          ],
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        n.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: c.subText, height: 1.45),
                      ),
                      const SizedBox(height: 9),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: c.toggleBg,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          n.addedOn,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: c.subText,
                          ),
                        ),
                      ),
                    ],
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

// ── Small glowing unread indicator ──────────────────────────────────────────
class _GlowDot extends StatelessWidget {
  const _GlowDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 9,
      height: 9,
      margin: const EdgeInsets.only(top: 3),
      decoration: BoxDecoration(
        color: AppTheme.divinMagenta,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppTheme.divinMagenta.withOpacity(0.55),
            blurRadius: 6,
            spreadRadius: 1,
          ),
        ],
      ),
    );
  }
}