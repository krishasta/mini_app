import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/power_analyzer_provider.dart';
import '../widgets/isometric_house_view.dart';
import 'settings_screen.dart';

class GrindSyncOverviewScreen extends StatefulWidget {
  const GrindSyncOverviewScreen({super.key});

  @override
  State<GrindSyncOverviewScreen> createState() =>
      _GrindSyncOverviewScreenState();
}

class _GrindSyncOverviewScreenState extends State<GrindSyncOverviewScreen>
    with SingleTickerProviderStateMixin {
  int _selectedDockIndex = 2; // 0: WiFi/Radio, 1: Solar, 2: Battery, 3: Lights
  late final AnimationController _waveController;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PowerAnalyzerProvider>();
    final telemetry = provider.latest;
    final liveVoltage = telemetry.voltageR > 0 ? telemetry.voltageR : 276.0;
    final accumulatedKWh = provider.accumulatedEnergyKWh;

    return Scaffold(
      backgroundColor: const Color(0xFF081217),
      body: Stack(
        children: [
          // 1. Cyber ambient radial backdrop
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0.0, -0.3),
                  radius: 1.2,
                  colors: [
                    Color(0xFF0F262F),
                    Color(0xFF09161E),
                    Color(0xFF050B0F),
                  ],
                  stops: [0.0, 0.55, 1.0],
                ),
              ),
            ),
          ),

          // 2. Content
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),

                // Top Bar: [< Back] - [Overview / My House] - [Settings ⚙️]
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Back Button
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: const Color(0xFF13222B).withValues(alpha: 0.8),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: const Color(0xFF203844),
                              width: 1.1,
                            ),
                          ),
                          child: const Icon(
                            Icons.chevron_left_rounded,
                            color: Colors.white,
                            size: 26,
                          ),
                        ),
                      ),

                      // Center Title
                      Column(
                        children: [
                          Text(
                            'Overview',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF7E9DAA),
                              letterSpacing: 0.5,
                            ),
                          ),
                          Text(
                            'My House',
                            style: GoogleFonts.inter(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),

                      // Settings Gear Button
                      GestureDetector(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => const SettingsScreen()),
                          );
                        },
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: const Color(0xFF13222B).withValues(alpha: 0.8),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: const Color(0xFF203844),
                              width: 1.1,
                            ),
                          ),
                          child: const Icon(
                            Icons.settings_outlined,
                            color: Color(0xFF86A5B3),
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                // Upper Half: Zoomed 3D House + Floating Battery Glass Card
                Expanded(
                  flex: 5,
                  child: Stack(
                    children: [
                      // Isometric Zoomed House
                      Positioned.fill(
                        child: IsometricHouseView(
                          zoomed: true,
                          liveKWh: accumulatedKWh,
                          batteryPercent: 65,
                        ),
                      ),

                      // Floating Frosted Battery Card (matching Right Phone mockup)
                      Positioned(
                        top: 24,
                        right: 20,
                        child: Container(
                          width: 175,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color:
                                const Color(0xFF102129).withValues(alpha: 0.88),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: const Color(0xFF244452),
                              width: 1.1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.4),
                                blurRadius: 16,
                                offset: const Offset(0, 4),
                              ),
                              BoxShadow(
                                color: const Color(0xFF00E5B0)
                                    .withValues(alpha: 0.12),
                                blurRadius: 12,
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Battery Icon + Title + %
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF19323E),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: const Color(0xFF00E5B0)
                                            .withValues(alpha: 0.35),
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.battery_charging_full_rounded,
                                      color: Color(0xFF00E5B0),
                                      size: 15,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Battery',
                                        style: GoogleFonts.inter(
                                          color: Colors.white,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        '65% percentage',
                                        style: GoogleFonts.inter(
                                          color: const Color(0xFF00E5B0),
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              // 6.4/9.8 kWh
                              Text(
                                '${accumulatedKWh.toStringAsFixed(1)}/9.8 kWh',
                                style: GoogleFonts.inter(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              const SizedBox(height: 8),
                              // See consumption pill button
                              Container(
                                width: double.infinity,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1B3340),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: const Color(0xFF2A4C5D),
                                    width: 1,
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    'See consumption',
                                    style: GoogleFonts.inter(
                                      color: const Color(0xFF90B7C7),
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Lower Half: Two Key Metric Cards (Temperature & Peak Voltage)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Row(
                    children: [
                      // Card 1: Temperature (with Radial Arc Gauge)
                      Expanded(
                        child: _buildTemperatureCard(),
                      ),
                      const SizedBox(width: 14),
                      // Card 2: Peak Voltage (with Sine Wave Oscillator)
                      Expanded(
                        child: _buildPeakVoltageCard(liveVoltage),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Bottom Floating Dock Bar: [WiFi] - [Solar] - [Battery (active)] - [Lightbulb]
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 48),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF102129).withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(36),
                      border: Border.all(
                        color: const Color(0xFF223E4C),
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.45),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildDockItem(
                            0, Icons.cell_tower_rounded, 'Grid / Telemetry'),
                        _buildDockItem(
                            1, Icons.solar_power_rounded, 'Solar Array'),
                        _buildDockItem(
                            2, Icons.battery_charging_full_rounded, 'Storage'),
                        _buildDockItem(
                            3, Icons.lightbulb_outline_rounded, 'Appliances'),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTemperatureCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF102129).withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFF223E4C),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: "Temperature" + ↗️
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Temperature',
                style: GoogleFonts.inter(
                  color: const Color(0xFF7E9DAA),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Icon(
                Icons.north_east_rounded,
                color: Color(0xFF7E9DAA),
                size: 14,
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Circular Radial Gauge Arc with "40.5°C"
          Center(
            child: SizedBox(
              width: 110,
              height: 70,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size: const Size(110, 70),
                    painter: _RadialGaugePainter(),
                  ),
                  Positioned(
                    bottom: 0,
                    child: Text(
                      '40.5°C',
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // "Safe range" Pill Badge
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF072B28),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFF00E5B0).withValues(alpha: 0.6),
                  width: 1,
                ),
              ),
              child: Text(
                'Safe range',
                style: GoogleFonts.inter(
                  color: const Color(0xFF00E5B0),
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPeakVoltageCard(double liveVoltage) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF102129).withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFF223E4C),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: "Peak voltage" + ↗️
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Peak voltage',
                style: GoogleFonts.inter(
                  color: const Color(0xFF7E9DAA),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Icon(
                Icons.north_east_rounded,
                color: Color(0xFF7E9DAA),
                size: 14,
              ),
            ],
          ),
          const SizedBox(height: 8),

          // "No major risk" Pill Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFF0B2931),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFF00E5B0).withValues(alpha: 0.4),
                width: 1,
              ),
            ),
            child: Text(
              'No major risk',
              style: GoogleFonts.inter(
                color: const Color(0xFF00E5B0),
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Large Voltage Reading: "276 V"
          Text(
            '${liveVoltage.toStringAsFixed(0)} V',
            style: GoogleFonts.inter(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
              letterSpacing: -0.3,
            ),
          ),

          const SizedBox(height: 8),

          // Sine Waveform / Harmonic Sparkline
          AnimatedBuilder(
            animation: _waveController,
            builder: (context, _) {
              return SizedBox(
                height: 28,
                width: double.infinity,
                child: CustomPaint(
                  painter: _SineWaveSparklinePainter(
                    phase: _waveController.value * 2 * math.pi,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDockItem(int index, IconData icon, String tooltip) {
    final isSelected = _selectedDockIndex == index;

    return GestureDetector(
      onTap: () => setState(() => _selectedDockIndex = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isSelected ? Colors.white : Colors.transparent,
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.white.withValues(alpha: 0.4),
                    blurRadius: 10,
                  ),
                  BoxShadow(
                    color: const Color(0xFF00E5B0).withValues(alpha: 0.4),
                    blurRadius: 14,
                  ),
                ]
              : null,
        ),
        child: Icon(
          icon,
          size: 20,
          color: isSelected ? const Color(0xFF0A1820) : const Color(0xFF7E9DAA),
        ),
      ),
    );
  }
}

/// Painter for the Temperature Radial Arc Gauge (Green-to-Cyan gradient arc)
class _RadialGaugePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height;
    final radius = size.width * 0.42;

    // Background track arc
    final trackPaint = Paint()
      ..color = const Color(0xFF1A323F)
      ..strokeWidth = 7
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: radius),
      math.pi,
      math.pi,
      false,
      trackPaint,
    );

    // Active Gradient Arc (Green to Cyan)
    final activePaint = Paint()
      ..shader = const SweepGradient(
        startAngle: math.pi,
        endAngle: 2 * math.pi,
        colors: [
          Color(0xFF22C55E),
          Color(0xFF00E5B0),
        ],
      ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: radius))
      ..strokeWidth = 7.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: radius),
      math.pi,
      math.pi * 0.72,
      false,
      activePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Painter for the live animated harmonic sine waveform sparkline
class _SineWaveSparklinePainter extends CustomPainter {
  final double phase;

  _SineWaveSparklinePainter({required this.phase});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cy = h / 2;

    final path = Path();
    for (double x = 0; x <= w; x += 2) {
      final t = (x / w) * 3 * math.pi;
      final y = cy + math.sin(t + phase) * (h * 0.38);
      if (x == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    // Glowing cyan line
    final glowPaint = Paint()
      ..color = const Color(0xFF00E5B0).withValues(alpha: 0.4)
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    canvas.drawPath(path, glowPaint);

    final linePaint = Paint()
      ..color = const Color(0xFF00E5B0)
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, linePaint);
  }

  @override
  bool shouldRepaint(covariant _SineWaveSparklinePainter oldDelegate) {
    return oldDelegate.phase != phase;
  }
}
