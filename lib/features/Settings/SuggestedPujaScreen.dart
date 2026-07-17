import 'package:astrologer_app/features/modal/PujaBookingModel.dart';
import 'package:flutter/material.dart';
import 'package:astrologer_app/core/config/theme_config.dart';
import 'package:astrologer_app/service/apiService.dart';

class PoojaBookingScreen extends StatefulWidget {
  const PoojaBookingScreen({super.key});

  @override
  State<PoojaBookingScreen> createState() => _PoojaBookingScreenState();
}

class _PoojaBookingScreenState extends State<PoojaBookingScreen> {
  bool isLoading = true;
  bool isError = false;
  List<PoojaBooking> bookings = [];

  @override
  void initState() {
    super.initState();
    fetchPoojaBookings();
  }

  Future<void> fetchPoojaBookings() async {
    setState(() {
      isLoading = true;
      isError = false;
    });

    try {
      final res = await ApiService().getPujaBooking();
      setState(() {
        bookings = res.data;
      });
    } catch (e) {
      isError = true;
      bookings = [];
    }

    setState(() => isLoading = false);
  }

  Future<void> startLivePooja(PoojaBooking booking) async {
    try {
      await ApiService().PoojaStartLive(booking.pujaBookingId.toString());

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text("Pooja started successfully"),
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppTheme.divinPurple,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }

      fetchPoojaBookings();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text("Failed to start pooja"),
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppTheme.divinMagenta,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        title: const Text('Pooja Bookings', style: TextStyle(fontWeight: FontWeight.w800)),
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
      body: _body(c),
    );
  }

  Widget _body(AppColors c) {
    if (isLoading) {
      return Center(child: CircularProgressIndicator(color: AppTheme.divinPurple));
    }

    if (isError) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.divinMagenta.withOpacity(0.10),
              ),
              child: Icon(Icons.error_outline_rounded, color: AppTheme.divinMagenta, size: 32),
            ),
            const SizedBox(height: 14),
            Text("Something went wrong", style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: c.text)),
            const SizedBox(height: 4),
            Text("Couldn't load your pooja bookings", style: TextStyle(fontSize: 12.5, color: c.subText)),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: fetchPoojaBookings,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.divinPurple,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              ),
              child: const Text("Retry", style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      );
    }

    if (bookings.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [AppTheme.divinGolden.withOpacity(0.16), AppTheme.divinPurple.withOpacity(0.16)],
                ),
              ),
              child: const Icon(Icons.self_improvement_rounded, size: 36, color: AppTheme.divinPurple),
            ),
            const SizedBox(height: 16),
            Text("No Pooja Bookings Found", style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: c.text)),
            const SizedBox(height: 4),
            Text("Bookings will appear here once scheduled", style: TextStyle(fontSize: 12.5, color: c.subText)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: fetchPoojaBookings,
      color: AppTheme.divinPurple,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: 10),
        itemCount: bookings.length,
        itemBuilder: (_, i) => _bookingCard(bookings[i], c),
      ),
    );
  }

  Widget _bookingCard(PoojaBooking b, AppColors c) {
    final bool canStartLive = b.paymentStatus == "Success" && b.isLive == false;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: b.isLive ? AppTheme.divinMagenta.withOpacity(0.35) : c.border,
          width: b.isLive ? 1.4 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.divinPurple.withOpacity(b.isLive ? 0.12 : 0.05),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 4,
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
              gradient: LinearGradient(
                colors: b.isLive
                    ? [AppTheme.divinMagenta, AppTheme.divinOrange]
                    : [AppTheme.divinGolden, AppTheme.divinPurple],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                colors: [AppTheme.divinGolden, AppTheme.divinPurple],
                              ),
                            ),
                            child: const Icon(Icons.local_fire_department_rounded, color: Colors.white, size: 16),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              b.pujaType,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, color: c.text),
                            ),
                          ),
                        ],
                      ),
                    ),
                    _statusChip(b.paymentStatus),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: c.toggleBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    "Booking ID: ${b.pujaBookingId}",
                    style: TextStyle(fontSize: 11, color: c.subText, fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _infoChip(
                      icon: Icons.calendar_today_rounded,
                      text: b.pujaDate.isEmpty ? "Date not assigned" : b.pujaDate,
                      c: c,
                    ),
                    if (b.startTime.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      _infoChip(
                        icon: Icons.access_time_rounded,
                        text: "${b.startTime}${b.endTime.isNotEmpty ? " - ${b.endTime}" : ""}",
                        c: c,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 14),
                Divider(color: c.divider, height: 1),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Amount", style: TextStyle(fontSize: 11, color: c.subText, fontWeight: FontWeight.w500)),
                        const SizedBox(height: 2),
                        Text(
                          "₹${b.pujaAmount}",
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: AppTheme.divinPurple),
                        ),
                      ],
                    ),
                    if (canStartLive)
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.divinPurple,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                        ).copyWith(
                          shadowColor: WidgetStatePropertyAll(AppTheme.divinPurple.withOpacity(0.4)),
                        ),
                        onPressed: () => startLivePooja(b),
                        icon: const Icon(Icons.play_arrow_rounded, size: 18),
                        label: const Text("Start Live", style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      )
                    else if (b.isLive)
                      _statusPill(
                        icon: Icons.podcasts_rounded,
                        text: "Live in progress",
                        color: AppTheme.divinMagenta,
                        pulsing: true,
                      )
                    else
                      _statusPill(
                        icon: Icons.hourglass_top_rounded,
                        text: "Awaiting payment",
                        color: AppTheme.divinOrange,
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

  Widget _infoChip({required IconData icon, required String text, required AppColors c}) {
    return Flexible(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: c.toggleBg,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: AppTheme.divinPurple),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                text,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11.5, color: c.text, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusChip(String status) {
    List<Color> colors;
    switch (status) {
      case "Success":
        colors = [const Color(0xFF2E9E5B), const Color(0xFF1F7A44)];
        break;
      case "Pending":
        colors = [AppTheme.divinOrange, AppTheme.divinGolden];
        break;
      default:
        colors = [Colors.grey.shade500, Colors.grey.shade600];
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: colors),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: colors.last.withOpacity(0.30), blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: Text(
        status,
        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
      ),
    );
  }

  Widget _statusPill({required IconData icon, required String text, required Color color, bool pulsing = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (pulsing)
            Container(
              width: 7,
              height: 7,
              margin: const EdgeInsets.only(right: 6),
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: color.withOpacity(0.6), blurRadius: 5, spreadRadius: 1)],
              ),
            )
          else
            Icon(icon, size: 14, color: color),
          if (!pulsing) const SizedBox(width: 5),
          Text(text, style: TextStyle(fontSize: 11.5, color: color, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}