import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Soft Neumorphic theme.
///
/// Every surface shares the same base colour as the page; depth comes only
/// from a pair of soft shadows (a light one up-left, a dark one down-right).
/// Accents are muted so they sit gently on the soft grey base.
class AppTheme {
  // ---------------------------------------------------------------------------
  // Neumorphic base tokens
  // ---------------------------------------------------------------------------
  static const Color neuBase = Color(0xFF1C2030); // page + card surface (dark)
  static const Color neuBaseRaised = Color(0xFF22263A); // slightly lifted fill
  static const Color neuBaseInset = Color(0xFF171A27); // pressed / well fill
  static const Color neuHighlight = Color(0xFF2A3048); // light edge
  static const Color neuShadowDark = Color(0xFF11131C); // dark edge

  static const Color neuBaseLight = Color(0xFFE4E9F0); // page + card surface (light)
  static const Color neuHighlightLight = Color(0xFFFFFFFF);
  static const Color neuShadowLightMode = Color(0xFFA9B6C8);

  // Dark palette (kept names for compatibility)
  static const Color darkAppBg = neuBase;
  static const Color darkHeaderBg = neuBase;
  static const Color darkCardBg = neuBase;
  static const Color darkCardInnerBg = neuBaseInset;
  static const Color darkCardHover = neuBaseRaised;
  static const Color darkChartBg = neuBaseInset;
  static const Color darkBorder = Color(0xFF2C3247);
  static const Color darkBorderSubtle = Color(0xFF262B3F);
  static const Color darkTextMain = Color(0xFFE8EBEF);
  static const Color darkTextMuted = Color(0xFFA2A9B3);
  static const Color darkTextDim = Color(0xFF737B86);

  // Former glass tokens, now solid neumorphic surfaces
  static const Color glassSurface = neuBase;
  static const Color glassSurfaceLight = neuBaseRaised;
  static const Color glassBorder = Color(0x00000000);
  static const Color glassHighlight = Color(0x0FFFFFFF);

  // Light palette
  static const Color lightAppBg = neuBaseLight;
  static const Color lightHeaderBg = neuBaseLight;
  static const Color lightCardBg = neuBaseLight;
  static const Color lightCardInnerBg = Color(0xFFDDE3EB);
  static const Color lightCardHover = Color(0xFFE9EDF3);
  static const Color lightChartBg = Color(0xFFDDE3EB);
  static const Color lightBorder = Color(0xFFD5DCE5);
  static const Color lightBorderSubtle = Color(0xFFCBD3DD);
  static const Color lightTextMain = Color(0xFF2F3742);
  static const Color lightTextMuted = Color(0xFF5E6874);
  static const Color lightTextDim = Color(0xFF8C95A1);

  static const LinearGradient lightBackgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [neuBaseLight, neuBaseLight, neuBaseLight],
  );

  // Phase colours (softened, same hues so R/Y/B stays recognisable)
  static const Color phaseR = Color(0xFFFF6B6B);
  static const Color phaseY = Color(0xFFFFC857);
  static const Color phaseB = Color(0xFF5B8CFF);

  // Soft accent & status colours
  static const Color brandTeal = Color(0xFF2DE2B0); // primary accent (soft mint)
  static const Color brandCyan = Color(0xFF7FF2D2); // unified: light mint
  static const Color brandOrange = Color(0xFFFF9A52);
  static const Color brandBlue = Color(0xFF2DE2B0); // unified: accent (phase B keeps blue)
  static const Color brandPurple = Color(0xFF2DE2B0); // unified: accent
  static const Color brandGreen = Color(0xFF4ADE80);
  static const Color brandYellow = Color(0xFFFFC857);
  static const Color brandRed = Color(0xFFFF6B6B);
  static const Color brandGray = Color(0xFF7D858F);

  // Legacy aliases
  static const Color rColor = brandOrange;
  static const Color green = brandGreen;
  static const Color yellow = brandYellow;
  static const Color red = brandRed;
  static const Color muted = darkTextMuted;
  static const Color blueAccent = brandBlue;

  // Oscilloscope
  static const Color scopeBg = neuBaseInset;
  static const Color scopePanelBg = neuBase;
  static const Color scopeGridMajor = Color(0xFF2A3048);
  static const Color scopeGridMinor = Color(0xFF2F3339);
  static const Color scopeCurrentColor = brandTeal;
  static const Color scopeVoltageColor = Color(0xFFFF6FD8);
  static const Color scopeAccent = Color(0xFFFFD580);
  static const Color scopeTextMain = darkTextMain;
  static const Color scopeSubtext = darkTextMuted;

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

  // ---------------------------------------------------------------------------
  // Neumorphic shadows
  // ---------------------------------------------------------------------------
  /// Large raised surface (cards, panels).
  /// Uses translucent white/black so it reads on both dark and light pages.
  static const List<BoxShadow> neuRaised = [
    BoxShadow(color: Color(0x14FFFFFF), offset: Offset(-5, -5), blurRadius: 12),
    BoxShadow(color: Color(0x66000000), offset: Offset(6, 6), blurRadius: 14),
  ];

  /// Small raised surface (chips, buttons, icon tiles).
  static const List<BoxShadow> neuRaisedSm = [
    BoxShadow(color: Color(0x12FFFFFF), offset: Offset(-2.5, -2.5), blurRadius: 6),
    BoxShadow(color: Color(0x59000000), offset: Offset(3, 3), blurRadius: 7),
  ];

  static const List<BoxShadow> neuRaisedLight = [
    BoxShadow(color: neuHighlightLight, offset: Offset(-6, -6), blurRadius: 14),
    BoxShadow(color: neuShadowLightMode, offset: Offset(6, 6), blurRadius: 14),
  ];

  static const List<BoxShadow> neuRaisedSmLight = [
    BoxShadow(color: neuHighlightLight, offset: Offset(-3, -3), blurRadius: 7),
    BoxShadow(color: neuShadowLightMode, offset: Offset(3, 3), blurRadius: 7),
  ];

  static List<BoxShadow> neuShadow(bool isDark, {bool small = false}) {
    if (isDark) return small ? neuRaisedSm : neuRaised;
    return small ? neuRaisedSmLight : neuRaisedLight;
  }

  /// Raised neumorphic decoration.
  static BoxDecoration neuDecoration({
    bool isDark = true,
    double borderRadius = 22,
    bool small = false,
    Color? color,
  }) {
    return BoxDecoration(
      color: color ?? (isDark ? neuBase : neuBaseLight),
      borderRadius: BorderRadius.circular(borderRadius),
      boxShadow: neuShadow(isDark, small: small),
    );
  }

  /// "Pressed in" decoration, used for wells, inputs and chart areas.
  static BoxDecoration neuInsetDecoration({
    bool isDark = true,
    double borderRadius = 18,
  }) {
    return BoxDecoration(
      borderRadius: BorderRadius.circular(borderRadius),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? const [Color(0xFF151824), Color(0xFF23283A)]
            : const [Color(0xFFD3DAE3), Color(0xFFEDF1F6)],
      ),
    );
  }

  /// Selectable chip/tile: pressed-in when selected, softly raised otherwise.
  static BoxDecoration neuChoice({
    required bool selected,
    bool isDark = true,
    double borderRadius = 16,
  }) {
    if (selected) {
      return neuInsetDecoration(isDark: isDark, borderRadius: borderRadius);
    }
    return neuDecoration(isDark: isDark, borderRadius: borderRadius, small: true);
  }

  // ---------------------------------------------------------------------------
  // ThemeData
  // ---------------------------------------------------------------------------
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: neuBase,
      canvasColor: neuBase,
      colorScheme: const ColorScheme.dark(
        primary: brandTeal,
        secondary: brandOrange,
        surface: neuBase,
        onSurface: darkTextMain,
        onPrimary: Color(0xFF1F2A27),
      ),
      textTheme: GoogleFonts.nunitoTextTheme(ThemeData.dark().textTheme),
      cardTheme: const CardThemeData(
        color: neuBase,
        elevation: 0,
        margin: EdgeInsets.zero,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: neuBase,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: neuBase,
        modalBackgroundColor: neuBase,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: neuBaseRaised,
        contentTextStyle: GoogleFonts.nunito(color: darkTextMain),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      dividerColor: darkBorder,
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? brandTeal : darkTextDim,
        ),
        trackColor: WidgetStateProperty.all(neuBaseInset),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: neuBaseInset,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: neuBase,
        selectedItemColor: brandTeal,
        unselectedItemColor: darkTextDim,
      ),
    );
  }

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: neuBaseLight,
      canvasColor: neuBaseLight,
      colorScheme: const ColorScheme.light(
        primary: Color(0xFF3FA587),
        secondary: brandOrange,
        surface: neuBaseLight,
        onSurface: lightTextMain,
      ),
      textTheme: GoogleFonts.nunitoTextTheme(ThemeData.light().textTheme),
      cardTheme: const CardThemeData(
        color: neuBaseLight,
        elevation: 0,
        margin: EdgeInsets.zero,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: neuBaseLight,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: lightCardInnerBg,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: neuBaseLight,
        selectedItemColor: Color(0xFF3FA587),
        unselectedItemColor: lightTextDim,
      ),
    );
  }

  // Adaptive helpers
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

  /// Former glass panel: now a raised neumorphic panel.
  /// [glow] adds a faint accent halo for emphasis.
  static BoxDecoration panelDecoration({
    Color? borderColor,
    Color? bgColor,
    double borderRadius = 22,
    bool glow = false,
    Color glowColor = brandTeal,
  }) {
    return BoxDecoration(
      color: bgColor ?? neuBase,
      borderRadius: BorderRadius.circular(borderRadius),
      border: borderColor == null
          ? null
          : Border.all(color: borderColor.withValues(alpha: 0.35), width: 1),
      boxShadow: [
        ...neuRaised,
        if (glow)
          BoxShadow(color: glowColor.withValues(alpha: 0.10), blurRadius: 18),
      ],
    );
  }

  static TextStyle tabularNumber({
    double fontSize = 16,
    FontWeight fontWeight = FontWeight.w700,
    Color color = darkTextMain,
    double? height,
  }) {
    return GoogleFonts.nunito(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  /// Former glass decoration: now a raised neumorphic surface.
  static BoxDecoration glassDecoration({
    double borderRadius = 24,
    Color? accentGlow,
    Color? borderColor,
  }) {
    return BoxDecoration(
      color: neuBase,
      borderRadius: BorderRadius.circular(borderRadius),
      border: borderColor == null
          ? null
          : Border.all(color: borderColor.withValues(alpha: 0.35), width: 1),
      boxShadow: [
        ...neuRaised,
        if (accentGlow != null)
          BoxShadow(color: accentGlow.withValues(alpha: 0.08), blurRadius: 18),
      ],
    );
  }
}

/// Raised neumorphic card. Kept the GlassCard name so existing screens work.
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
    this.borderRadius = 26,
    this.accentGlow,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: AppTheme.glassDecoration(
        borderRadius: borderRadius,
        accentGlow: accentGlow,
        borderColor: borderColor,
      ),
      child: child,
    );
  }
}

/// Convenience neumorphic card for new code.
class NeuCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;
  final bool inset;
  final bool small;

  const NeuCard({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius = 24,
    this.inset = false,
    this.small = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: padding,
      decoration: inset
          ? AppTheme.neuInsetDecoration(isDark: isDark, borderRadius: borderRadius)
          : AppTheme.neuDecoration(
              isDark: isDark,
              borderRadius: borderRadius,
              small: small,
            ),
      child: child,
    );
  }
}

/// Tap target that sinks slightly when pressed (neumorphic press feel).
/// Drop-in for simple GestureDetector(onTap:, child:) usages.
class NeuPressable extends StatefulWidget {
  final VoidCallback? onTap;
  final Widget? child;
  final HitTestBehavior? behavior;

  const NeuPressable({super.key, this.onTap, this.child, this.behavior});

  @override
  State<NeuPressable> createState() => _NeuPressableState();
}

class _NeuPressableState extends State<NeuPressable> {
  bool _pressed = false;

  void _set(bool v) {
    if (_pressed != v) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: widget.behavior,
      onTap: widget.onTap,
      onTapDown: widget.onTap == null ? null : (_) => _set(true),
      onTapUp: widget.onTap == null ? null : (_) => _set(false),
      onTapCancel: widget.onTap == null ? null : () => _set(false),
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
