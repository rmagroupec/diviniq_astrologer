import 'package:astrologer_app/core/config/theme_config.dart';
import 'package:astrologer_app/core/providers/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class AppearanceScreen extends StatelessWidget {
  const AppearanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final themeMode = themeProvider.themeMode;
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        title: const Text('Appearance', style: TextStyle(fontWeight: FontWeight.w800)),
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
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
        children: [
          Text(
            'THEME',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
              color: c.subText,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Choose how DivinIQ looks on this device.',
            style: TextStyle(fontSize: 12.5, color: c.subText),
          ),
          const SizedBox(height: 16),

          _ThemeOptionTile(
            title: 'System Default',
            subtitle: 'Follow device theme automatically',
            icon: Icons.settings_suggest_rounded,
            selected: themeMode == ThemeMode.system,
            onTap: () => themeProvider.setTheme(ThemeMode.system),
          ),
          const SizedBox(height: 12),
          _ThemeOptionTile(
            title: 'Light Mode',
            subtitle: 'Bright and clean, always on',
            icon: Icons.light_mode_rounded,
            selected: themeMode == ThemeMode.light,
            onTap: () => themeProvider.setTheme(ThemeMode.light),
          ),
          const SizedBox(height: 12),
          _ThemeOptionTile(
            title: 'Dark Mode',
            subtitle: 'Easier on the eyes at night',
            icon: Icons.dark_mode_rounded,
            selected: themeMode == ThemeMode.dark,
            onTap: () => themeProvider.setTheme(ThemeMode.dark),
          ),
        ],
      ),
    );
  }
}

class _ThemeOptionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ThemeOptionTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? AppTheme.divinPurple.withOpacity(0.07) : c.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppTheme.divinPurple.withOpacity(0.35) : c.border,
            width: selected ? 1.4 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: AppTheme.divinPurple.withOpacity(selected ? 0.12 : 0.04),
              blurRadius: selected ? 14 : 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // Icon badge — gradient when selected, muted otherwise
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: selected
                    ? const LinearGradient(
                        begin: Alignment.topLeft, end: Alignment.bottomRight,
                        colors: [AppTheme.divinGolden, AppTheme.divinPurple],
                      )
                    : null,
                color: selected ? null : c.toggleBg,
              ),
              child: Icon(
                icon,
                color: selected ? Colors.white : c.subText,
                size: 22,
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      fontSize: 14,
                      color: c.text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 11.5, color: c.subText),
                  ),
                ],
              ),
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: selected
                  ? Container(
                      key: const ValueKey('selected'),
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinPurple]),
                      ),
                      child: const Icon(Icons.check_rounded, color: Colors.white, size: 16),
                    )
                  : Icon(
                      Icons.radio_button_unchecked_rounded,
                      key: const ValueKey('unselected'),
                      color: c.subText.withOpacity(0.5),
                      size: 22,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}