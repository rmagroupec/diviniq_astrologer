import 'package:astrologer_app/core/config/theme_config.dart';
import 'package:astrologer_app/core/utils/size_config.dart';
import 'package:astrologer_app/core/widgets/ThemeGradientButton.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class Referastrologer extends StatefulWidget {
  const Referastrologer({super.key});

  @override
  State<Referastrologer> createState() => _ReferastrologerState();
}

class _ReferastrologerState extends State<Referastrologer> {
  static const String referralCode = "MTKy0Dg="; // TODO: wire to real API value

  void _copyCode(BuildContext context) {
    Clipboard.setData(const ClipboardData(text: referralCode));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Referral code copied!'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppTheme.divinPurple,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        title: const Text('Refer Astrologer', style: TextStyle(fontWeight: FontWeight.w800)),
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
          // ── Referral code hero card ─────────────────────────────
          Container(
            margin: EdgeInsets.fromLTRB(FigmaSize.w(20), FigmaSize.h(20), FigmaSize.w(20), FigmaSize.h(16)),
            padding: EdgeInsets.symmetric(horizontal: FigmaSize.w(24), vertical: FigmaSize.h(24)),
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: [AppTheme.divinPurple, Color(0xFF5B2569)],
              ),
              boxShadow: [
                BoxShadow(color: AppTheme.divinPurple.withOpacity(0.35), blurRadius: 24, offset: const Offset(0, 12)),
              ],
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinOrange]),
                    boxShadow: [BoxShadow(color: AppTheme.divinGolden.withOpacity(0.4), blurRadius: 14, offset: const Offset(0, 4))],
                  ),
                  child: const Icon(Icons.card_giftcard_rounded, color: Colors.white, size: 22),
                ),
                SizedBox(height: FigmaSize.h(12)),
                Text(
                  "Your Referral Code",
                  style: TextStyle(
                    fontSize: FigmaSize.w(13),
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withOpacity(0.85),
                  ),
                ),
                SizedBox(height: FigmaSize.h(16)),
                GestureDetector(
                  onTap: () => _copyCode(context),
                  child: DottedBorder(
                    options: RectDottedBorderOptions(
                      color: AppTheme.divinGolden,
                      strokeWidth: 1.6,
                      dashPattern: const [6, 4],
                    ),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        vertical: FigmaSize.h(16),
                        horizontal: FigmaSize.w(36),
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            referralCode,
                            style: TextStyle(
                              fontSize: FigmaSize.w(16),
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                          SizedBox(width: FigmaSize.w(10)),
                          Icon(Icons.copy_rounded, size: FigmaSize.w(15), color: AppTheme.divinGolden),
                        ],
                      ),
                    ),
                  ),
                ),
                SizedBox(height: FigmaSize.h(10)),
                GestureDetector(
                  onTap: () => _copyCode(context),
                  child: Text(
                    "Tap to copy",
                    style: TextStyle(
                      fontSize: FigmaSize.w(12.5),
                      fontWeight: FontWeight.w700,
                      color: AppTheme.divinGolden,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Referred astrologers list / empty state ─────────────
          Padding(
            padding: EdgeInsets.symmetric(horizontal: FigmaSize.w(20)),
            child: Row(
              children: [
                Container(
                  width: 4, height: 16,
                  decoration: BoxDecoration(color: AppTheme.divinPurple, borderRadius: BorderRadius.circular(2)),
                ),
                SizedBox(width: FigmaSize.w(8)),
                Text(
                  'Your Referrals',
                  style: TextStyle(fontSize: FigmaSize.w(14.5), fontWeight: FontWeight.w800, color: c.text),
                ),
              ],
            ),
          ),

          Expanded(
            child: Center(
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
                    child: const Icon(Icons.people_alt_rounded, size: 36, color: AppTheme.divinPurple),
                  ),
                  SizedBox(height: FigmaSize.h(16)),
                  Text(
                    "No referrals yet",
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: FigmaSize.w(14), color: c.text),
                  ),
                  SizedBox(height: FigmaSize.h(4)),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: FigmaSize.w(40)),
                    child: Text(
                      "Share your code with fellow astrologers to see them here",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: FigmaSize.w(12.5), color: c.subText),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(FigmaSize.w(16)),
          child: GradientButton(
            title: "+ Refer an Astrologer",
            onTap: () {
              // your action here
            },
          ),
        ),
      ),
    );
  }
}