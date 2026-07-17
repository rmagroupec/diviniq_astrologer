import 'package:astrologer_app/core/config/theme_config.dart';
import 'package:astrologer_app/core/utils/size_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

class RoundedIconForHome extends StatelessWidget {
  final String iconPath;
  final String label;
  final VoidCallback onTap;
  final int accentIndex; // rotates the badge gradient across grid items

  const RoundedIconForHome({
    super.key,
    required this.iconPath,
    required this.label,
    required this.onTap,
    this.accentIndex = 0,
  });

  static const List<List<Color>> _accentSets = [
    [AppTheme.divinGolden, AppTheme.divinPurple],
    [AppTheme.divinMagenta, AppTheme.divinPurple],
    [AppTheme.divinOrange, AppTheme.divinGolden],
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.colors; // ← was missing entirely, this is the fix
    final gradient = _accentSets[accentIndex % _accentSets.length];

    return GestureDetector(
      onTap: onTap,
      child: Container(
        child: Column(
          children: [
           Container(
              width: FigmaSize.w(52),
              height: FigmaSize.h(52),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                colors: [
                  AppTheme.divinPurple,
                  AppTheme.divinMagenta,
                  AppTheme.divinOrange,
                  AppTheme.divinGolden,
                ],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: SvgPicture.asset(
                  iconPath,
                  height: FigmaSize.h(30),
                  width: FigmaSize.w(30),
                ),
              ),
            ),
            SizedBox(height: FigmaSize.h(6)),
            Text(
              label,
              style: TextStyle(
                fontSize: FigmaSize.w(13),
                color: c.text, // ← FIX: was Colors.black, invisible in dark mode
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}