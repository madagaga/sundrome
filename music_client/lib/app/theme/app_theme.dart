import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  AppTheme._();

  // ═══════════════════════════════════════════════════════════
  // WARM PALETTE — Direction A "Sun Faded"
  // To switch themes: update the semantic tokens section below
  // ═══════════════════════════════════════════════════════════
  static const Color _wBg        = Color(0xFFE8DDC6);
  static const Color _wSurface   = Color(0xFFF6EBD3);
  static const Color _wElevated  = Color(0xFFF0E4CC);
  static const Color _wPrimary   = Color(0xFFB53A2A);
  static const Color _wPrimaryDp = Color(0xFF7A2418);
  static const Color _wSecondary = Color(0xFFC97B22);
  static const Color _wGreen     = Color(0xFF5B7548);
  static const Color _wInk       = Color(0xFF2B1A10);
  static const Color _wInkMid    = Color(0xFF6B4F3A);
  static const Color _wInkMuted  = Color(0xFF9C7E61);
  static const Color _wBorder    = Color(0x2D2B1A10); // rgba(43,26,16,0.18)

  // ═══════════════════════════════════════════════════════════
  // DARK PALETTE — "Midnight Neon" (kept for future switching)
  // ═══════════════════════════════════════════════════════════
  static const Color _dBg        = Color(0xFF080B18);
  static const Color _dSurface   = Color(0xFF0F1424);
  static const Color _dPrimary   = Color(0xFFFF4D6D);
  static const Color _dSecondary = Color(0xFF00D2FF);
  static const Color _dTextDis   = Color(0xFF4A5578);

  // ═══════════════════════════════════════════════════════════
  // SEMANTIC TOKENS — currently pointing to warm palette
  // Swap these assignments to switch to dark palette
  // ═══════════════════════════════════════════════════════════
  static const Color background    = _wBg;
  static const Color surface       = _wSurface;
  static const Color elevated      = _wElevated;
  static const Color primary       = _wPrimary;
  static const Color primaryDeep   = _wPrimaryDp;
  static const Color secondary     = _wSecondary;
  static const Color accent        = _wGreen;
  static const Color textPrimary   = _wInk;
  static const Color textSecondary = _wInkMid;
  static const Color textMuted     = _wInkMuted;
  static const Color border        = _wBorder;

  // Legacy names kept so unrewritten widgets don't break
  static const Color backgroundDark = _dBg;
  static const Color cardDark       = _dSurface;
  static const Color lightGray      = Color(0xFFF7F7F7);
  static const Color mediumGray     = Color(0xFFE5E5E5);
  static const Color darkGray       = Color(0xFF8E8E93);
  static const Color textGray       = Color(0xFF666666);
  static const Color textDisabled   = _dTextDis;

  // ═══════════════════════════════════════════════════════════
  // TYPOGRAPHY HELPERS
  // ═══════════════════════════════════════════════════════════

  /// Display / title — Fraunces serif, italic by default
  static TextStyle display(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color? color,
    bool italic = true,
    double? letterSpacing,
    double? height,
  }) =>
      GoogleFonts.fraunces(
        fontSize: size,
        fontStyle: italic ? FontStyle.italic : FontStyle.normal,
        fontWeight: weight,
        color: color ?? textPrimary,
        letterSpacing: letterSpacing,
        height: height,
      );

  /// Label / caption — JetBrains Mono, uppercase
  static TextStyle label(
    double size, {
    Color? color,
    double letterSpacing = 1.5,
    FontWeight weight = FontWeight.w600,
  }) =>
      GoogleFonts.jetBrainsMono(
        fontSize: size,
        letterSpacing: letterSpacing,
        color: color ?? textMuted,
        fontWeight: weight,
      );

  /// Body / UI text — Inter
  static TextStyle body(
    double size, {
    Color? color,
    FontWeight weight = FontWeight.w400,
    FontStyle style = FontStyle.normal,
  }) =>
      GoogleFonts.inter(
        fontSize: size,
        color: color ?? textPrimary,
        fontWeight: weight,
        fontStyle: style,
      );

  // ═══════════════════════════════════════════════════════════
  // THEME DATA
  // ═══════════════════════════════════════════════════════════

  static final ThemeData warmTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    primaryColor: primary,
    scaffoldBackgroundColor: background,
    colorScheme: const ColorScheme.light(
      primary: primary,
      secondary: secondary,
      surface: surface,
      onPrimary: _wSurface,
      onSecondary: _wSurface,
      onSurface: textPrimary,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      foregroundColor: textPrimary,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: GoogleFonts.fraunces(
        color: textPrimary,
        fontSize: 24,
        fontStyle: FontStyle.italic,
        fontWeight: FontWeight.w400,
      ),
      iconTheme: const IconThemeData(color: textPrimary, size: 24),
    ),
    dividerTheme: const DividerThemeData(color: border, thickness: 1),
    textTheme: TextTheme(
      displayLarge:  display(34),
      displayMedium: display(28),
      displaySmall:  display(22),
      headlineMedium: display(18),
      bodyLarge:  body(16),
      bodyMedium: body(14),
      bodySmall:  body(12, color: textMuted),
    ),
    cardTheme: CardThemeData(
      color: surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: border, width: 1),
      ),
    ),
    listTileTheme: const ListTileThemeData(
      contentPadding: EdgeInsets.symmetric(horizontal: 16),
      minLeadingWidth: 0,
      minVerticalPadding: 8,
    ),
    iconTheme: const IconThemeData(color: textPrimary, size: 24),
    inputDecorationTheme: const InputDecorationTheme(
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      hintStyle: TextStyle(color: textMuted),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: surface,
      textStyle: body(14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: border),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: textPrimary,
      contentTextStyle: body(14, color: _wSurface),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: primary),
    sliderTheme: SliderThemeData(
      activeTrackColor: primary,
      inactiveTrackColor: border,
      thumbColor: primary,
      overlayColor: primary.withValues(alpha: 0.12),
      trackHeight: 3,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
      overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
    ),
    cupertinoOverrideTheme: const CupertinoThemeData(
      primaryColor: primary,
      barBackgroundColor: background,
      scaffoldBackgroundColor: background,
      textTheme: CupertinoTextThemeData(primaryColor: primary),
    ),
  );

  // Dark theme kept for future switching — values are self-contained
  static final ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    primaryColor: _dPrimary,
    scaffoldBackgroundColor: _dBg,
    colorScheme: const ColorScheme.dark(
      primary: _dPrimary,
      secondary: _dSecondary,
      surface: _dSurface,
      onPrimary: Colors.white,
      onSecondary: Colors.white,
      onSurface: Colors.white,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: _dBg,
      foregroundColor: Colors.white,
      elevation: 0,
    ),
    cardTheme: CardThemeData(
      color: _dSurface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: _dPrimary.withValues(alpha: 0.15), width: 1),
      ),
    ),
    iconTheme: const IconThemeData(color: Colors.white, size: 24),
    dividerTheme: const DividerThemeData(color: _dSurface, thickness: 0.5),
    cupertinoOverrideTheme: const CupertinoThemeData(
      primaryColor: _dPrimary,
      barBackgroundColor: _dBg,
      scaffoldBackgroundColor: _dBg,
      textTheme: CupertinoTextThemeData(primaryColor: _dPrimary),
    ),
  );
}
