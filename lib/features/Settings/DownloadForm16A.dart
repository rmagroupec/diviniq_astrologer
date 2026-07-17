// lib/features/Settings/DownloadForm16A.dart
// ── DivinIQ theme + premium visual pass ───────────────────────────────────────
// ── Zero logic changes ────────────────────────────────────────────────────────

import 'package:astrologer_app/core/config/theme_config.dart';
import 'package:astrologer_app/core/utils/size_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

class Downloadform16a extends StatefulWidget {
  const Downloadform16a({super.key});

  @override
  State<Downloadform16a> createState() => _Downloadform16aState();
}

class _Downloadform16aState extends State<Downloadform16a> {
  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        title: const Text('Download Form 16A', style: TextStyle(fontWeight: FontWeight.w800)),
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
      body: Padding(
        padding: EdgeInsets.symmetric(vertical: FigmaSize.h(18), horizontal: FigmaSize.w(16)),
        child: ListView.builder(
          itemCount : 6,
          shrinkWrap: true,
          physics   : const AlwaysScrollableScrollPhysics(),
          itemBuilder: (context, index) {
            return Container(
              margin: EdgeInsets.only(bottom: FigmaSize.h(12)),
              padding: EdgeInsets.symmetric(horizontal: FigmaSize.w(14), vertical: FigmaSize.h(12)),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: c.border),
                boxShadow: [
                  BoxShadow(color: AppTheme.divinPurple.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4)),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinPurple]),
                    ),
                    child: const Icon(Icons.description_rounded, color: Colors.white, size: 18),
                  ),
                  SizedBox(width: FigmaSize.w(12)),
                  Expanded(
                    child: Text(
                      'GSFPP1020J_2025-26',
                      style: TextStyle(
                        fontSize  : FigmaSize.w(13.5),
                        fontWeight: FontWeight.w700,
                        color     : c.text,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      // TODO: wire actual download action
                    },
                    child: Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinOrange]),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(color: AppTheme.divinGolden.withOpacity(0.35), blurRadius: 8, offset: const Offset(0, 3)),
                        ],
                      ),
                      child: SvgPicture.asset(
                        'assets/images/download.svg',
                        width: FigmaSize.w(15),
                        height: FigmaSize.h(15),
                        colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}