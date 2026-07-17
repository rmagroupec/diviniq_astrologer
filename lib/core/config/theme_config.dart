// lib/core/config/theme_config.dart
// DivinIQ theme system — same structure as the reference config, DivinIQ palette.
// All screens use Theme.of(context) colors — no hardcoded Colors.white/black.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppTheme {
  // ── Brand colors (same in both modes) ──────────────────────────────────────
  static const Color divinPurple  = Color(0xFF773389); // primary
  static const Color divinMagenta = Color(0xFFB53F66); // secondary / accent
  static const Color divinOrange  = Color(0xFFDF6A45); // "IQ" / warm accent
  static const Color divinGolden  = Color(0xFFEE9E36); // highlight / premium accent
  static const Color divinBeige   = Color(0xFFD1B9B0); // soft ring / border tint
  static const Color divinOffWhite= Color(0xFFEAE8E7); // background tint

  // Aliases so existing code referencing these names keeps working.
  static const Color primaryColor = divinPurple;
  static const Color accentColor  = divinMagenta;

  // ── Semantic tokens — light ────────────────────────────────────────────────
  static const Color _lightBg           = divinOffWhite;
  static const Color _lightSurface      = Colors.white;
  static const Color _lightCardBorder   = Color(0xFFE5DCD8); // beige-tinted border
  static const Color _lightText         = Colors.black;
  static const Color _lightSubText      = Color(0xFF6C7278);
  static const Color _lightDivider      = Color(0xFFE8E1DE);
  static const Color _lightToggleBg     = Color(0xFFF1ECEA);

  // ── Semantic tokens — dark ─────────────────────────────────────────────────
  static const Color _darkBg            = Color(0xFF14101A); // purple-tinted near-black
  static const Color _darkSurface       = Color(0xFF231B29); // purple-tinted elevated surface
  static const Color _darkCardBorder    = Color(0xFF3A2E42);
  static const Color _darkText          = Color(0xFFF0ECEF);
  static const Color _darkSubText       = Color(0xFFAFA0B3);
  static const Color _darkDivider       = Color(0xFF3A2E42);
  static const Color _darkToggleBg      = Color(0xFF2E2435);

  // ─────────────────────────────────────────────────────────────────────────
  // LIGHT THEME
  // ─────────────────────────────────────────────────────────────────────────
  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness  : Brightness.light,

    colorScheme: const ColorScheme(
      brightness       : Brightness.light,
      primary          : divinPurple,
      onPrimary        : Colors.white,
      secondary        : divinMagenta,
      onSecondary      : Colors.white,
      error            : divinMagenta,
      onError          : Colors.white,
      surface          : _lightSurface,
      onSurface        : _lightText,
    ),

    scaffoldBackgroundColor: _lightBg,

    // AppBar
    appBarTheme: const AppBarTheme(
      backgroundColor    : divinPurple,
      foregroundColor    : Colors.white,
      elevation          : 0,
      systemOverlayStyle : SystemUiOverlayStyle(
        statusBarColor           : Colors.transparent,
        statusBarIconBrightness  : Brightness.light,
      ),
      titleTextStyle: TextStyle(
          color     : Colors.white,
          fontSize  : 16,
          fontWeight: FontWeight.w600),
      iconTheme: IconThemeData(color: Colors.white),
    ),

    // Cards
    cardTheme: CardThemeData(
      color        : _lightSurface,
      elevation    : 0,
      shape        : RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side        : const BorderSide(color: _lightCardBorder),
      ),
    ),

    // Divider
    dividerTheme: const DividerThemeData(color: _lightDivider, thickness: 1),

    // Input
    inputDecorationTheme: InputDecorationTheme(
      filled         : true,
      fillColor      : _lightSurface,
      hintStyle      : const TextStyle(color: _lightSubText, fontSize: 13),
      contentPadding : const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide  : const BorderSide(color: _lightCardBorder)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide  : const BorderSide(color: _lightCardBorder)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide  : const BorderSide(color: divinPurple, width: 2)),
      errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide  : const BorderSide(color: divinMagenta)),
    ),

    // Elevated button
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: divinPurple,
        foregroundColor: Colors.white,
        elevation      : 0,
        shape          : RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8)),
      ),
    ),

    // Outlined button
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: divinMagenta,
        side           : const BorderSide(color: divinMagenta),
        shape          : RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8)),
      ),
    ),

    // ListTile
    listTileTheme: const ListTileThemeData(
      iconColor      : divinPurple,
      textColor      : _lightText,
    ),

    // Switch
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? Colors.white : Colors.grey),
      trackColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? divinPurple : Colors.grey.shade300),
    ),

    // Text
    textTheme: const TextTheme(
      displayLarge : TextStyle(color: _lightText),
      displayMedium: TextStyle(color: _lightText),
      displaySmall : TextStyle(color: _lightText),
      headlineLarge: TextStyle(color: _lightText),
      headlineMedium:TextStyle(color: _lightText),
      headlineSmall: TextStyle(color: _lightText),
      titleLarge   : TextStyle(color: _lightText),
      titleMedium  : TextStyle(color: _lightText),
      titleSmall   : TextStyle(color: _lightText),
      bodyLarge    : TextStyle(color: _lightText),
      bodyMedium   : TextStyle(color: _lightSubText),
      bodySmall    : TextStyle(color: _lightSubText),
      labelLarge   : TextStyle(color: _lightSubText),
      labelMedium  : TextStyle(color: _lightSubText),
      labelSmall   : TextStyle(color: _lightSubText),
    ),

    // Checkbox
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? divinPurple : Colors.transparent),
      checkColor: WidgetStateProperty.all(Colors.white),
      side       : const BorderSide(color: _lightCardBorder),
    ),

    // Bottom sheet
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: _lightSurface,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    ),

    // Dialog
    dialogTheme: DialogThemeData(
      backgroundColor: _lightSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),

    // Snackbar
    snackBarTheme: SnackBarThemeData(
      behavior        : SnackBarBehavior.floating,
      backgroundColor : const Color(0xFF33263B), // purple-tinted dark
      contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    ),

    extensions: [
      AppColors.light,
    ],
  );

  // ─────────────────────────────────────────────────────────────────────────
  // DARK THEME
  // ─────────────────────────────────────────────────────────────────────────
  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness  : Brightness.dark,

    colorScheme: const ColorScheme(
      brightness  : Brightness.dark,
      primary     : divinPurple,
      onPrimary   : Colors.white,
      secondary   : divinMagenta,
      onSecondary : Colors.white,
      error       : divinMagenta,
      onError     : Colors.white,
      surface     : _darkSurface,
      onSurface   : _darkText,
    ),

    scaffoldBackgroundColor: _darkBg,

    appBarTheme: const AppBarTheme(
      backgroundColor    : Color(0xFF1E1624),
      foregroundColor    : Colors.white,
      elevation          : 0,
      systemOverlayStyle : SystemUiOverlayStyle(
        statusBarColor          : Colors.transparent,
        statusBarIconBrightness : Brightness.light,
      ),
      titleTextStyle: TextStyle(
          color     : Colors.white,
          fontSize  : 16,
          fontWeight: FontWeight.w600),
      iconTheme: IconThemeData(color: Colors.white),
    ),

    cardTheme: CardThemeData(
      color    : _darkSurface,
      elevation: 0,
      shape    : RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side        : const BorderSide(color: _darkCardBorder),
      ),
    ),

    dividerTheme: const DividerThemeData(color: _darkDivider, thickness: 1),

    inputDecorationTheme: InputDecorationTheme(
      filled        : true,
      fillColor     : _darkSurface,
      hintStyle     : const TextStyle(color: _darkSubText, fontSize: 13),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide  : const BorderSide(color: _darkCardBorder)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide  : const BorderSide(color: _darkCardBorder)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide  : const BorderSide(color: divinGolden, width: 2)), // gold pops on dark
      errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide  : const BorderSide(color: divinMagenta)),
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: divinPurple,
        foregroundColor: Colors.white,
        elevation      : 0,
        shape          : RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8)),
      ),
    ),

    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: divinGolden,
        side           : const BorderSide(color: divinGolden),
        shape          : RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8)),
      ),
    ),

    listTileTheme: const ListTileThemeData(
      iconColor: divinGolden,
      textColor: _darkText,
    ),

    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? Colors.black : Colors.grey.shade600),
      trackColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? divinGolden : Colors.grey.shade700),
    ),

    textTheme: const TextTheme(
      displayLarge : TextStyle(color: _darkText),
      displayMedium: TextStyle(color: _darkText),
      displaySmall : TextStyle(color: _darkText),
      headlineLarge: TextStyle(color: _darkText),
      headlineMedium:TextStyle(color: _darkText),
      headlineSmall: TextStyle(color: _darkText),
      titleLarge   : TextStyle(color: _darkText),
      titleMedium  : TextStyle(color: _darkText),
      titleSmall   : TextStyle(color: _darkText),
      bodyLarge    : TextStyle(color: _darkText),
      bodyMedium   : TextStyle(color: _darkSubText),
      bodySmall    : TextStyle(color: _darkSubText),
      labelLarge   : TextStyle(color: _darkSubText),
      labelMedium  : TextStyle(color: _darkSubText),
      labelSmall   : TextStyle(color: _darkSubText),
    ),

    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? divinGolden : Colors.transparent),
      checkColor: WidgetStateProperty.all(Colors.black),
      side       : const BorderSide(color: _darkCardBorder),
    ),

    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: _darkSurface,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    ),

    dialogTheme: DialogThemeData(
      backgroundColor: _darkSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),

    snackBarTheme: SnackBarThemeData(
      behavior        : SnackBarBehavior.floating,
      backgroundColor : const Color(0xFF2E2435),
      contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    ),

    extensions: [
      AppColors.dark,
    ],
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// AppColors ThemeExtension — access custom semantic + brand colors anywhere via:
//   final c = Theme.of(context).extension<AppColors>()!;
//   c.cardBg, c.toggleBg, c.subText, c.border, c.purple, c.magenta, c.gold, etc.
// ─────────────────────────────────────────────────────────────────────────────
class AppColors extends ThemeExtension<AppColors> {
  final Color bg;
  final Color surface;
  final Color border;
  final Color text;
  final Color subText;
  final Color divider;
  final Color toggleBg;
  // Brand accents, exposed directly so screens don't need AppTheme.* imports
  final Color purple;
  final Color magenta;
  final Color orange;
  final Color gold;
  final Color beige;

  const AppColors({
    required this.bg,
    required this.surface,
    required this.border,
    required this.text,
    required this.subText,
    required this.divider,
    required this.toggleBg,
    required this.purple,
    required this.magenta,
    required this.orange,
    required this.gold,
    required this.beige,
  });

  static const light = AppColors(
    bg      : Color(0xFFEAE8E7),
    surface : Colors.white,
    border  : Color(0xFFE5DCD8),
    text    : Colors.black,
    subText : Color(0xFF6C7278),
    divider : Color(0xFFE8E1DE),
    toggleBg: Color(0xFFF1ECEA),
    purple  : Color(0xFF773389),
    magenta : Color(0xFFB53F66),
    orange  : Color(0xFFDF6A45),
    gold    : Color(0xFFEE9E36),
    beige   : Color(0xFFD1B9B0),
  );

  static const dark = AppColors(
    bg      : Color(0xFF14101A),
    surface : Color(0xFF231B29),
    border  : Color(0xFF3A2E42),
    text    : Color(0xFFF0ECEF),
    subText : Color(0xFFAFA0B3),
    divider : Color(0xFF3A2E42),
    toggleBg: Color(0xFF2E2435),
    purple  : Color(0xFF773389),
    magenta : Color(0xFFB53F66),
    orange  : Color(0xFFDF6A45),
    gold    : Color(0xFFEE9E36),
    beige   : Color(0xFFD1B9B0),
  );

  @override
  AppColors copyWith({
    Color? bg, Color? surface, Color? border,
    Color? text, Color? subText, Color? divider, Color? toggleBg,
    Color? purple, Color? magenta, Color? orange, Color? gold, Color? beige,
  }) => AppColors(
    bg      : bg       ?? this.bg,
    surface : surface  ?? this.surface,
    border  : border   ?? this.border,
    text    : text     ?? this.text,
    subText : subText  ?? this.subText,
    divider : divider  ?? this.divider,
    toggleBg: toggleBg ?? this.toggleBg,
    purple  : purple   ?? this.purple,
    magenta : magenta  ?? this.magenta,
    orange  : orange   ?? this.orange,
    gold    : gold     ?? this.gold,
    beige   : beige    ?? this.beige,
  );

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    return AppColors(
      bg      : Color.lerp(bg,       other.bg,       t)!,
      surface : Color.lerp(surface,  other.surface,  t)!,
      border  : Color.lerp(border,   other.border,   t)!,
      text    : Color.lerp(text,     other.text,     t)!,
      subText : Color.lerp(subText,  other.subText,  t)!,
      divider : Color.lerp(divider,  other.divider,  t)!,
      toggleBg: Color.lerp(toggleBg, other.toggleBg, t)!,
      purple  : Color.lerp(purple,   other.purple,   t)!,
      magenta : Color.lerp(magenta,  other.magenta,  t)!,
      orange  : Color.lerp(orange,   other.orange,   t)!,
      gold    : Color.lerp(gold,     other.gold,     t)!,
      beige   : Color.lerp(beige,    other.beige,    t)!,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Convenience extension — use context.colors.bg instead of
// Theme.of(context).extension<AppColors>()!.bg
// ─────────────────────────────────────────────────────────────────────────────
extension AppColorsX on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
  bool      get isDark  => Theme.of(this).brightness == Brightness.dark;
}