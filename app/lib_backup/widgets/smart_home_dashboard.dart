import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/power_analyzer_provider.dart';
import '../services/mqtt_service.dart';

class SmartHomeDashboardView extends StatefulWidget {
  const SmartHomeDashboardView({super.key});

  @override
  State<SmartHomeDashboardView> createState() => _SmartHomeDashboardViewState();
}

class _SmartHomeDashboardViewState extends State<SmartHomeDashboardView> with TickerProviderStateMixin {
  late final AnimationController _waveController;
  late final AnimationController _equalizerController;
  late int _selectedHourIndex;

  @override
  void initState() {
    super.initState();
    // Select the time slot matching the current phone time (0..5 for 12AM, 4AM, 8AM, 12PM, 4PM, 8PM)
    _selectedHourIndex = (DateTime.now().hour ~/ 4).clamp(0, 5);

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();

    _equalizerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _waveController.dispose();
    _equalizerController.dispose();
    super.dispose();
  }

  String _getTimeGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PowerAnalyzerProvider>();
    final isDark = provider.isDarkMode;
    final liveKw = provider.currentLiveKw;

    // Design Tokens matching reference
    final cardBg = isDark ? const Color(0xFF141F32) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF1E2D48) : const Color(0xFFEDE8DF);
    final textMain = isDark ? Colors.white : const Color(0xFF1A1D20);
    final textMuted = isDark ? const Color(0xFF94A3B8) : const Color(0xFF7A838F);
    final accentGold = const Color(0xFFF5B853);
    final accentGreen = const Color(0xFF22C55E);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. HEADER: Avatar + Greeting
        Row(
          children: [
            // Avatar with border
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
                border: Border.all(
                  color: isDark ? const Color(0xFF38E1B0).withValues(alpha: 0.6) : const Color(0xFFCBD5E1),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: ClipOval(
                child: Center(
                  child: Icon(
                    Icons.person_rounded,
                    size: 28,
                    color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${_getTimeGreeting()} ${provider.userName}',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: textMain,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: provider.connectionStatus == ConnectionStatus.connected
                              ? const Color(0xFF22C55E)
                              : const Color(0xFFF59E0B),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        provider.connectionStatus == ConnectionStatus.connected
                            ? 'Live Meter Connected (${provider.packetCount} pkts)'
                            : 'Offline Simulator Mode',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: provider.connectionStatus == ConnectionStatus.connected
                              ? (isDark ? const Color(0xFF38E1B0) : const Color(0xFF0D9488))
                              : textMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // 2. HERO: Today's Consumption + 3D Isometric Smart House
        Container(
          height: 175,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: cardBorder, width: 1.2),
            boxShadow: isDark
                ? null
                : [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.04),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Stack(
            children: [
              // Left: Consumption Typography
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "Today's Consumption",
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(
                      begin: provider.accumulatedEnergyWh,
                      end: provider.accumulatedEnergyWh,
                    ),
                    duration: const Duration(milliseconds: 400),
                    builder: (context, val, _) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            val.toStringAsFixed(1),
                            style: GoogleFonts.inter(
                              fontSize: 30,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.5,
                              color: textMain,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Wh',
                            style: GoogleFonts.inter(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: textMain,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: accentGreen.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '⚡ Active Grid Stream',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: accentGreen,
                      ),
                    ),
                  ),
                ],
              ),

              // Right: 3D Isometric Smart House Visual with Glowing Energy Line
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                width: 150,
                child: CustomPaint(
                  painter: IsometricSmartHousePainter(isDark: isDark),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 3. TWO MIDDLE KPI CARDS (Current Power & Total Energy)
        Row(
          children: [
            // Card 1: Current Power (Real-time power with equalizer bars)
            Expanded(
              child: Container(
                height: 165,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: cardBorder, width: 1.2),
                  boxShadow: isDark
                      ? null
                      : [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Current Power',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: textMain,
                          ),
                        ),
                        Text(
                          'Real-Time Power',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: textMuted,
                          ),
                        ),
                      ],
                    ),
                    TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: liveKw, end: liveKw),
                      duration: const Duration(milliseconds: 300),
                      builder: (context, val, _) {
                        return Text(
                          '${val > 0 ? val.toStringAsFixed(2) : '1.31'} kW',
                          style: GoogleFonts.inter(
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                            color: textMain,
                          ),
                        );
                      },
                    ),
                    // Waveform equalizer bars
                    SizedBox(
                      height: 28,
                      width: double.infinity,
                      child: AnimatedBuilder(
                        animation: _equalizerController,
                        builder: (context, _) {
                          return CustomPaint(
                            painter: EqualizerBarsPainter(
                              progress: _equalizerController.value,
                              color: accentGold,
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Card 2: Total Energy (Power Produced with smooth sine wave)
            Expanded(
              child: Container(
                height: 165,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: cardBorder, width: 1.2),
                  boxShadow: isDark
                      ? null
                      : [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Total Energy',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: textMain,
                          ),
                        ),
                        Text(
                          'Power Produced',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: textMuted,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '${provider.accumulatedEnergyKWh.toStringAsFixed(2)} kWh',
                      style: GoogleFonts.inter(
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        color: textMain,
                      ),
                    ),
                    // Flowing smooth green sine wave with live node
                    SizedBox(
                      height: 28,
                      width: double.infinity,
                      child: AnimatedBuilder(
                        animation: _waveController,
                        builder: (context, _) {
                          return CustomPaint(
                            painter: SmoothSineWavePainter(
                              phase: _waveController.value * 2 * math.pi,
                              color: accentGreen,
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // 4. BOTTOM GRAPH CARD: 24% Energy Generation (Shaded Area Chart)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: cardBorder, width: 1.2),
            boxShadow: isDark
                ? null
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header (with View More option removed)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '24%',
                        style: GoogleFonts.inter(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          color: textMain,
                        ),
                      ),
                      Text(
                        'Energy Generation',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: textMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Shaded Ribbon Area Chart with Cursor & Time Labels
              SizedBox(
                height: 130,
                child: EnergyGenerationChart(
                  selectedIndex: _selectedHourIndex,
                  onSelect: (index) => setState(() => _selectedHourIndex = index),
                  isDark: isDark,
                  accentColor: accentGold,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}

/// 3D Isometric Smart House Painter matching reference aesthetic
class IsometricSmartHousePainter extends CustomPainter {
  final bool isDark;

  const IsometricSmartHousePainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Roof & walls color palette
    final roofColor = const Color(0xFFE26A45); // Warm terracotta red-orange roof
    final roofSide = const Color(0xFFC75330);
    final wallColor = isDark ? const Color(0xFF2C3B53) : const Color(0xFFF3F4F6);
    final wallSide = isDark ? const Color(0xFF1E2D44) : const Color(0xFFE2E8F0);
    final windowColor = const Color(0xFF7DD3FC);
    final shadowPaint = Paint()..color = Colors.black.withValues(alpha: isDark ? 0.25 : 0.08);

    // Drop shadow
    final shadowPath = Path()
      ..moveTo(w * 0.1, h * 0.85)
      ..lineTo(w * 0.9, h * 0.85)
      ..lineTo(w * 0.7, h * 0.95)
      ..lineTo(w * 0.2, h * 0.95)
      ..close();
    canvas.drawPath(shadowPath, shadowPaint);

    // House Walls
    final wallFront = Path()
      ..moveTo(w * 0.35, h * 0.50)
      ..lineTo(w * 0.85, h * 0.40)
      ..lineTo(w * 0.85, h * 0.82)
      ..lineTo(w * 0.35, h * 0.85)
      ..close();
    canvas.drawPath(wallFront, Paint()..color = wallColor);

    final wallLeft = Path()
      ..moveTo(w * 0.12, h * 0.42)
      ..lineTo(w * 0.35, h * 0.50)
      ..lineTo(w * 0.35, h * 0.85)
      ..lineTo(w * 0.12, h * 0.75)
      ..close();
    canvas.drawPath(wallLeft, Paint()..color = wallSide);

    // Windows
    final win1 = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.44, h * 0.52, w * 0.12, h * 0.16),
      const Radius.circular(3),
    );
    canvas.drawRRect(win1, Paint()..color = windowColor);

    final win2 = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.65, h * 0.50, w * 0.12, h * 0.16),
      const Radius.circular(3),
    );
    canvas.drawRRect(win2, Paint()..color = windowColor);

    // Terracotta Roof
    final roofMain = Path()
      ..moveTo(w * 0.35, h * 0.20)
      ..lineTo(w * 0.92, h * 0.38)
      ..lineTo(w * 0.35, h * 0.50)
      ..lineTo(w * 0.10, h * 0.42)
      ..close();
    canvas.drawPath(roofMain, Paint()..color = roofColor);

    final roofCap = Path()
      ..moveTo(w * 0.35, h * 0.20)
      ..lineTo(w * 0.10, h * 0.42)
      ..lineTo(w * 0.35, h * 0.50)
      ..close();
    canvas.drawPath(roofCap, Paint()..color = roofSide);

    // Chimney
    final chimney = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.45, h * 0.15, w * 0.08, h * 0.16),
      const Radius.circular(2),
    );
    canvas.drawRRect(chimney, Paint()..color = wallColor);

    // Glowing Yellow Power Node Dot on House Front
    final nodeCenter = Offset(w * 0.28, h * 0.72);
    canvas.drawCircle(
      nodeCenter,
      8,
      Paint()..color = const Color(0xFFF5B853).withValues(alpha: 0.3),
    );
    canvas.drawCircle(
      nodeCenter,
      4.5,
      Paint()..color = const Color(0xFFF5B853),
    );

    // Energy Circuit Route Line coming from left
    final linePaint = Paint()
      ..color = const Color(0xFFF5B853).withValues(alpha: 0.65)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    final circuitPath = Path()
      ..moveTo(-w * 0.8, h * 0.45)
      ..quadraticBezierTo(-w * 0.2, h * 0.72, nodeCenter.dx, nodeCenter.dy);
    canvas.drawPath(circuitPath, linePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Equalizer frequency bars animation
class EqualizerBarsPainter extends CustomPainter {
  final double progress;
  final Color color;

  const EqualizerBarsPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    const barCount = 18;
    final barWidth = (size.width - (barCount - 1) * 3) / barCount;
    final midH = size.height / 2;

    for (int i = 0; i < barCount; i++) {
      final x = i * (barWidth + 3);
      // Generate mountain-shaped wave that animates with progress
      final distFromCenter = (i - (barCount / 2)).abs() / (barCount / 2);
      final heightFactor = math.sin((i * 0.35) + (progress * math.pi * 2)) * 0.4 + 0.6;
      final barHeight = (size.height * (1.0 - (distFromCenter * 0.75))) * heightFactor;

      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(x + barWidth / 2, midH),
          width: barWidth,
          height: math.max(barHeight, 3.0),
        ),
        const Radius.circular(2),
      );

      final alpha = (1.0 - (distFromCenter * 0.6)).clamp(0.25, 1.0);
      canvas.drawRRect(rect, Paint()..color = color.withValues(alpha: alpha));
    }
  }

  @override
  bool shouldRepaint(covariant EqualizerBarsPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

/// Flowing smooth green sine wave with live node
class SmoothSineWavePainter extends CustomPainter {
  final double phase;
  final Color color;

  const SmoothSineWavePainter({required this.phase, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final midY = size.height / 2;
    final amplitude = size.height * 0.38;

    final path = Path();
    const steps = 60;
    for (int i = 0; i <= steps; i++) {
      final x = (i / steps) * size.width;
      final y = midY + math.sin((i / steps) * 4 * math.pi + phase) * amplitude;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    final wavePaint = Paint()
      ..color = color.withValues(alpha: 0.5)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    canvas.drawPath(path, wavePaint);

    // Live moving node on the wave
    final nodeX = size.width * 0.5;
    final nodeY = midY + math.sin((0.5 * 4 * math.pi) + phase) * amplitude;
    canvas.drawCircle(Offset(nodeX, nodeY), 5, Paint()..color = color);
    canvas.drawCircle(Offset(nodeX, nodeY), 8, Paint()..color = color.withValues(alpha: 0.3));
  }

  @override
  bool shouldRepaint(covariant SmoothSineWavePainter oldDelegate) {
    return oldDelegate.phase != phase;
  }
}

/// Energy Generation 24h Area Chart with hatched texture & interactive cursor
class EnergyGenerationChart extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final bool isDark;
  final Color accentColor;

  const EnergyGenerationChart({
    super.key,
    required this.selectedIndex,
    required this.onSelect,
    required this.isDark,
    required this.accentColor,
  });

  static const times = ['12 AM', '4 AM', '8 AM', '12 PM', '4 PM', '8 PM'];
  static const kwhValues = [0.6, 1.2, 2.8, 3.8, 2.1, 0.9];

  @override
  Widget build(BuildContext context) {
    final textMuted = isDark ? const Color(0xFF94A3B8) : const Color(0xFF7A838F);

    return LayoutBuilder(
      builder: (context, constraints) {
        final h = constraints.maxHeight;
        final chartH = h - 24;

        return Stack(
          children: [
            // Hatched Shaded Area Canvas
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: chartH,
              child: CustomPaint(
                painter: HatchedAreaRibbonPainter(
                  isDark: isDark,
                  accentColor: accentColor,
                ),
              ),
            ),

            // Interactive Cursor Line & Tooltip Pill for selected item
            Positioned.fill(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(times.length, (index) {
                  final isSelected = index == selectedIndex;
                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onSelect(index),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Top chart cursor section
                          SizedBox(
                            height: chartH,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                if (isSelected) ...[
                                  // Vertical dashed / solid indicator line
                                  Container(
                                    width: 1.5,
                                    height: chartH,
                                    color: isDark ? Colors.white70 : const Color(0xFF1E293B),
                                  ),
                                  // Highlighted yellow pill badge "2.8 kWh"
                                  Positioned(
                                    top: chartH * 0.35,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: accentColor,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: isDark ? const Color(0xFF0F172A) : Colors.white,
                                          width: 1.2,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(alpha: 0.15),
                                            blurRadius: 4,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: Text(
                                        '${kwhValues[index]} kWh',
                                        style: GoogleFonts.inter(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.bold,
                                          color: const Color(0xFF0F172A),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),

                          // Bottom Time Label
                          Text(
                            times[index],
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                              color: isSelected
                                  ? (isDark ? Colors.white : const Color(0xFF1A1D20))
                                  : textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Hatched Area Ribbon Painter matching the reference curve
class HatchedAreaRibbonPainter extends CustomPainter {
  final bool isDark;
  final Color accentColor;

  const HatchedAreaRibbonPainter({required this.isDark, required this.accentColor});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Top and Bottom curve control points for ribbon
    final topPath = Path()
      ..moveTo(0, h * 0.70)
      ..cubicTo(w * 0.25, h * 0.65, w * 0.45, h * 0.25, w * 0.65, h * 0.30)
      ..cubicTo(w * 0.85, h * 0.35, w * 0.95, h * 0.15, w, h * 0.18);

    final bottomPath = Path()
      ..moveTo(0, h * 0.85)
      ..cubicTo(w * 0.25, h * 0.80, w * 0.45, h * 0.45, w * 0.65, h * 0.50)
      ..cubicTo(w * 0.85, h * 0.55, w * 0.95, h * 0.35, w, h * 0.38);

    // Complete ribbon polygon
    final ribbonPath = Path.from(topPath)
      ..lineTo(w, h * 0.38)
      ..cubicTo(w * 0.95, h * 0.35, w * 0.85, h * 0.55, w * 0.65, h * 0.50)
      ..cubicTo(w * 0.45, h * 0.45, w * 0.25, h * 0.80, 0, h * 0.85)
      ..close();

    // Fill with soft semi-transparent gradient
    final fillPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          accentColor.withValues(alpha: isDark ? 0.2 : 0.15),
          const Color(0xFF38E1B0).withValues(alpha: isDark ? 0.15 : 0.10),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawPath(ribbonPath, fillPaint);

    // Draw dashed / dotted bounding stroke lines
    final strokePaint = Paint()
      ..color = (isDark ? Colors.white : const Color(0xFF64748B)).withValues(alpha: 0.4)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    canvas.drawPath(topPath, strokePaint);
    canvas.drawPath(bottomPath, strokePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
