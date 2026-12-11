import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Sleek Glassmorphic Dark Theme Palette
  static const Color darkAppBg = Color(0xFF050811);
  static const Color darkHeaderBg = Color(0xFF090E1A);
  static const Color darkCardBg = Color(0xFF0E1628);
  static const Color darkCardInnerBg = Color(0xFF141F36);
  static const Color darkCardHover = Color(0xFF1A2845);
  static const Color darkChartBg = Color(0xFF0E1628);
  static const Color darkBorder = Color(0xFF1F2E4D);
  static const Color darkBorderSubtle = Color(0xFF162138);
  static const Color darkTextMain = Color(0xFFF8FAFC);
  static const Color darkTextMuted = Color(0xFF94A3B8);
  static const Color darkTextDim = Color(0xFF64748B);

  // Glassmorphic surface tokens
  static const Color glassSurface = Color(0xB30F172A);
  static const Color glassSurfaceLight = Color(0x801E293B);
  static const Color glassBorder = Color(0x2EFFFFFF);
  static const Color glassHighlight = Color(0x14FFFFFF);

  // Home Energy App Light Theme Palette (Page 6 & 11 Reference)
  static const Color lightAppBg = Color(0xFFF8FAFC);
  static const Color lightHeaderBg = Color(0xFFFFFFFF);
  static const Color lightCardBg = Color(0xFFFFFFFF);
  static const Color lightCardInnerBg = Color(0xFFF1F5F9);
  static const Color lightCardHover = Color(0xFFE2E8F0);
  static const Color lightChartBg = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE2E8F0);
  static const Color lightBorderSubtle = Color(0xFFCBD5E1);
  static const Color lightTextMain = Color(0xFF0F172A);
  static const Color lightTextMuted = Color(0xFF475569);
  static const Color lightTextDim = Color(0xFF94A3B8);

  // Dynamic light mode gradient (Page 6 reference: clean soft white/slate gradient)
  static const LinearGradient lightBackgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFFF1F5F9),
      Color(0xFFF8FAFC),
      Color(0xFFFFFFFF),
    ],
  );

  // Phase Colors (Consistent across all screens)
  static const Color phaseR = Color(0xFFEF4444); // Red
  static const Color phaseY = Color(0xFFFACC15); // Amber
  static const Color phaseB = Color(0xFF3B82F6); // Blue

  // Home Energy Accent & Status Colors
  static const Color brandTeal = Color(0xFF38E1B0);   // Primary action, LIVE badge, AC teal
  static const Color brandCyan = Color(0xFF00E5FF);   // Waveforms & glow
  static const Color brandOrange = Color(0xFFFF8A3D); // Water heater, warning, energy orange
  static const Color brandBlue = Color(0xFF3B82F6);   // Air Conditioner blue, grid
  static const Color brandPurple = Color(0xFF8B5CF6); // Train sensors, badges
  static const Color brandGreen = Color(0xFF22C55E);  // ON state, success, positive delta
  static const Color brandYellow = Color(0xFFFACC15); // Report card, lighting, caution
  static const Color brandRed = Color(0xFFEF4444);    // Over-voltage, high draw, error
  static const Color brandGray = Color(0xFF64748B);   // IDLE state, inactive

  // Legacy aliases for backward compatibility
  static const Color rColor = brandOrange;
  static const Color green = brandGreen;
  static const Color yellow = brandYellow;
  static const Color red = brandRed;
  static const Color muted = darkTextMuted;
  static const Color blueAccent = brandBlue;

  // Oscilloscope theme
  static const Color scopeBg = Color(0xFF080D18);
  static const Color scopePanelBg = Color(0xFF0F1728);
  static const Color scopeGridMajor = Color(0xFF1E2D48);
  static const Color scopeGridMinor = Color(0xFF131D30);
  static const Color scopeCurrentColor = Color(0xFF38E1B0); // Neon teal
  static const Color scopeVoltageColor = Color(0xFFFF2EC4); // Neon magenta
  static const Color scopeAccent = Color(0xFFFFD166);
  static const Color scopeTextMain = Color(0xFFF1F5F9);
  static const Color scopeSubtext = Color(0xFF94A3B8);

  // Defaults
  static const Color appBg = darkAppBg;
  static const Color headerBg = darkHeaderBg;
  static const Color cardBg = darkCardBg;
  static const Color chartBg = darkChartBg;
  static const Color border = darkBorder;
  static const Color surface = darkCardBg;
  static const Color surfaceLight = darkCardHover;
  static const Color cardBorder = darkBorder;
  static const Color textMain = darkTextMain;
  static const Color textMuted = darkTextMuted;
  static const Color textDim = darkTextDim;
  static const Color ch1Current = scopeCurrentColor;
  static const Color ch2Voltage = scopeVoltageColor;
  static const Color phaseAccent = yellow;
  static const Color harmonicRed = rColor;
  static const Color statusGreen = green;
  static const Color statusYellow = yellow;
  static const Color statusRed = red;

  // Dark Theme Definition
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: darkAppBg,
      colorScheme: const ColorScheme.dark(
        primary: brandTeal,
        secondary: brandOrange,
        surface: darkCardBg,
        onSurface: darkTextMain,
      ),
      textTheme: GoogleFonts.interTextTheme(
        ThemeData.dark().textTheme,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: darkAppBg,
        selectedItemColor: brandTeal,
        unselectedItemColor: darkTextDim,
      ),
    );
  }

  // Light Theme Definition
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: lightAppBg,
      colorScheme: const ColorScheme.light(
        primary: Color(0xFF0D9488),
        secondary: brandOrange,
        surface: lightCardBg,
        onSurface: lightTextMain,
      ),
      textTheme: GoogleFonts.interTextTheme(
        ThemeData.light().textTheme,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: lightCardBg,
        selectedItemColor: Color(0xFF0D9488),
        unselectedItemColor: lightTextDim,
      ),
    );
  }

  // Adaptive Helpers
  static Color getAppBg(bool isDark) => isDark ? darkAppBg : lightAppBg;
  static Color getHeaderBg(bool isDark) => isDark ? darkHeaderBg : lightHeaderBg;
  static Color getCardBg(bool isDark) => isDark ? darkCardBg : lightCardBg;
  static Color getCardInnerBg(bool isDark) => isDark ? darkCardInnerBg : lightCardInnerBg;
  static Color getBorder(bool isDark) => isDark ? darkBorder : lightBorder;
  static Color getTextMain(bool isDark) => isDark ? darkTextMain : lightTextMain;
  static Color getTextMuted(bool isDark) => isDark ? darkTextMuted : lightTextMuted;
  static Color getTextDim(bool isDark) => isDark ? darkTextDim : lightTextDim;

  static Color thdColor(double pct) {
    if (pct <= 5.0) return brandGreen;
    if (pct <= 10.0) return brandYellow;
    return brandRed;
  }

  static Color pfColor(double pf) {
    if (pf >= 0.9) return brandGreen;
    if (pf >= 0.7) return brandYellow;
    return brandRed;
  }

  static Color cfColor(double cf) {
    if (cf >= 1.3 && cf <= 1.6) return brandGreen;
    if (cf >= 1.2 && cf <= 2.0) return brandYellow;
    return brandRed;
  }

  static BoxDecoration panelDecoration({
    Color? borderColor,
    Color? bgColor,
    double borderRadius = 20,
    bool glow = false,
    Color glowColor = brandTeal,
  }) {
    return BoxDecoration(
      color: bgColor ?? glassSurface,
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(
        color: borderColor ?? glassBorder,
        width: 1,
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.35),
          blurRadius: 20,
          offset: const Offset(0, 8),
        ),
        if (glow)
          BoxShadow(
            color: glowColor.withValues(alpha: 0.18),
            blurRadius: 18,
            spreadRadius: 1,
          ),
      ],
    );
  }

  static TextStyle tabularNumber({
    double fontSize = 16,
    FontWeight fontWeight = FontWeight.w700,
    Color color = darkTextMain,
    double? height,
  }) {
    return GoogleFonts.inter(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static BoxDecoration glassDecoration({
    double borderRadius = 22,
    Color? accentGlow,
    Color? borderColor,
  }) {
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          const Color(0xFF162238).withValues(alpha: 0.78),
          const Color(0xFF0B1220).withValues(alpha: 0.88),
        ],
      ),
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(
        color: borderColor ?? Colors.white.withValues(alpha: 0.12),
        width: 1.1,
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.4),
          blurRadius: 24,
          offset: const Offset(0, 10),
        ),
        if (accentGlow != null)
          BoxShadow(
            color: accentGlow.withValues(alpha: 0.16),
            blurRadius: 20,
            spreadRadius: 0,
          ),
      ],
    );
  }
}

/// Frosted glassmorphic card with BackdropFilter blur, 24px radius, and 1px border.
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;
  final Color? accentGlow;
  final Color? borderColor;

  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius = 24,
    this.accentGlow,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.38),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
          if (accentGlow != null)
            BoxShadow(
              color: accentGlow!.withValues(alpha: 0.14),
              blurRadius: 20,
            ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  const Color(0xFF172540).withValues(alpha: 0.72),
                  const Color(0xFF0A1120).withValues(alpha: 0.85),
                ],
              ),
              borderRadius: BorderRadius.circular(borderRadius),
              border: Border.all(
                color: borderColor ?? Colors.white.withValues(alpha: 0.12),
                width: 1.0,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
