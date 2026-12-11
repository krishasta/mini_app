import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/device_load_breakdown.dart';
import '../providers/power_analyzer_provider.dart';

/// Helper to render icon by name
IconData getApplianceIcon(String iconName) {
  switch (iconName) {
    case 'snowflake':
      return Icons.ac_unit_rounded;
    case 'water_drop':
      return Icons.water_drop_outlined;
    case 'electric_car':
    case 'ev_station':
      return Icons.electric_car_rounded;
    case 'kitchen':
    case 'refrigerator':
      return Icons.kitchen_outlined;
    case 'local_laundry_service':
      return Icons.local_laundry_service_outlined;
    case 'tv':
      return Icons.tv_rounded;
    case 'microwave':
      return Icons.microwave_outlined;
    case 'lightbulb':
      return Icons.lightbulb_outline_rounded;
    case 'mode_fan':
      return Icons.toys_outlined;
    case 'laptop':
      return Icons.laptop_mac_rounded;
    case 'router':
      return Icons.router_outlined;
    default:
      return Icons.power_rounded;
  }
}

/// Custom Sparkline Painter for smooth mini line charts
class SparklinePainter extends CustomPainter {
  final List<double> data;
  final Color color;
  final bool isFilled;

  SparklinePainter({
    required this.data,
    required this.color,
    this.isFilled = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final minVal = data.reduce(math.min);
    final maxVal = data.reduce(math.max);
    final range = (maxVal - minVal) == 0 ? 1.0 : (maxVal - minVal);

    final path = Path();
    for (int i = 0; i < data.length; i++) {
      final x = (i / (data.length - 1)) * size.width;
      final normalized = (data[i] - minVal) / range;
      final y = size.height - (normalized * (size.height - 6)) - 3;

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(path, paint);

    if (isFilled) {
      final fillPath = Path.from(path)
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();

      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: 0.25),
            color.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

      canvas.drawPath(fillPath, fillPaint);
    }
  }

  @override
  bool shouldRepaint(covariant SparklinePainter oldDelegate) => true;
}

// ============================================================
// 1. BENTO GRID VIEW (Page 2 Reference)
// ============================================================
class BentoGridView extends StatelessWidget {
  final List<TrackedAppliance> appliances;
  final bool isDark;

  const BentoGridView({
    super.key,
    required this.appliances,
    required this.isDark,
  });

  void _showApplianceModal(BuildContext context, TrackedAppliance app) {
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? const Color(0xFF131D30) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: app.themeColor.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(getApplianceIcon(app.iconName), color: app.themeColor, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          app.name,
                          style: GoogleFonts.inter(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : const Color(0xFF0F172A),
                          ),
                        ),
                        Text(
                          app.runtimeStatus,
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: app.isOn
                          ? const Color(0xFF22C55E).withValues(alpha: 0.15)
                          : const Color(0xFF64748B).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      app.isOn ? 'ON' : 'IDLE',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: app.isOn ? const Color(0xFF22C55E) : const Color(0xFF94A3B8),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Current Draw',
                    style: GoogleFonts.inter(color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)),
                  ),
                  Text(
                    '${app.baseKw.toStringAsFixed(2)} kW',
                    style: GoogleFonts.inter(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: app.themeColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 50,
                width: double.infinity,
                child: CustomPaint(
                  painter: SparklinePainter(
                    data: app.sparkline,
                    color: app.themeColor,
                    isFilled: true,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF38E1B0),
                    foregroundColor: const Color(0xFF0B111E),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: Text('Close', style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final laptops = appliances.firstWhere((a) => a.id == 'laptops', orElse: () => appliances[0]);
    final fans = appliances.firstWhere((a) => a.id == 'fans', orElse: () => appliances.length > 1 ? appliances[1] : appliances[0]);
    final lights = appliances.firstWhere((a) => a.id == 'lights', orElse: () => appliances.length > 2 ? appliances[2] : appliances[0]);
    final miniAppliances = appliances.where((a) => a.id != 'laptops' && a.id != 'fans' && a.id != 'lights').toList();

    final cardBg = isDark ? const Color(0xFF131D30) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF1E2D48) : const Color(0xFFE2E8F0);
    final textMain = isDark ? Colors.white : const Color(0xFF0F172A);

    return Column(
      children: [
        // Row 1: Laptops/PCs (Large Left) and Fans + Lights (Right)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Laptops / PCs / Chargers (Large Card)
            Expanded(
              child: GestureDetector(
                onTap: () => _showApplianceModal(context, laptops),
                child: Container(
                  height: 190,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: cardBorder, width: 1.2),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFF22C55E).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.laptop_mac_rounded, color: Color(0xFF22C55E), size: 22),
                          ),
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF22C55E).withValues(alpha: 0.15),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.bolt_rounded, color: Color(0xFF22C55E), size: 14),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            laptops.name,
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${laptops.baseKw.toStringAsFixed(2)} kW',
                            style: GoogleFonts.inter(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: textMain,
                            ),
                          ),
                          const SizedBox(height: 10),
                          // Energy bar segments
                          Row(
                            children: List.generate(6, (index) {
                              return Expanded(
                                child: Container(
                                  height: 6,
                                  margin: EdgeInsets.only(right: index < 5 ? 4 : 0),
                                  decoration: BoxDecoration(
                                    color: index < 5 ? const Color(0xFF22C55E) : cardBorder,
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Right Column: Ceiling Fans (top) and LED Tube Lights (bottom)
            Expanded(
              child: Column(
                children: [
                  // Fans
                  GestureDetector(
                    onTap: () => _showApplianceModal(context, fans),
                    child: Container(
                      height: 90,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: cardBorder, width: 1.2),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF5B8DEF).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.mode_fan_off_outlined, color: Color(0xFF5B8DEF), size: 18),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  fans.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
                                  ),
                                ),
                                Text(
                                  '${fans.baseKw.toStringAsFixed(2)} kW',
                                  style: GoogleFonts.inter(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: textMain,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Lights
                  GestureDetector(
                    onTap: () => _showApplianceModal(context, lights),
                    child: Container(
                      height: 90,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: cardBorder, width: 1.2),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFACC15).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.lightbulb_outline_rounded, color: Color(0xFFFACC15), size: 18),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  lights.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
                                  ),
                                ),
                                Text(
                                  '${lights.baseKw.toStringAsFixed(2)} kW',
                                  style: GoogleFonts.inter(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: textMain,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (miniAppliances.isNotEmpty) ...[
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 0.95,
            ),
            itemCount: miniAppliances.length,
            itemBuilder: (context, index) {
              final app = miniAppliances[index];
              return GestureDetector(
                onTap: () => _showApplianceModal(context, app),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: cardBorder, width: 1.1),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(getApplianceIcon(app.iconName), color: app.themeColor, size: 20),
                      const SizedBox(height: 6),
                      Text(
                        '${app.baseKw.toStringAsFixed(2)} kW',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: textMain,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}

// ============================================================
// 2. 2x2 SPARKLINE CARDS GRID (Page 6, 8, 11 Reference)
// ============================================================
class TwoByTwoGridView extends StatelessWidget {
  final List<TrackedAppliance> appliances;
  final bool isDark;

  const TwoByTwoGridView({
    super.key,
    required this.appliances,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final cardBg = isDark ? const Color(0xFF131D30) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF1E2D48) : const Color(0xFFE2E8F0);
    final textMain = isDark ? Colors.white : const Color(0xFF0F172A);
    final textMuted = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    final top4 = appliances.take(4).toList();

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.98,
      ),
      itemCount: top4.length,
      itemBuilder: (context, index) {
        final app = top4[index];
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: cardBorder, width: 1.2),
            boxShadow: isDark
                ? null
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: app.themeColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(getApplianceIcon(app.iconName), color: app.themeColor, size: 18),
                  ),
                  Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: app.isOn ? const Color(0xFF22C55E) : const Color(0xFF94A3B8),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        app.isOn ? 'ON' : 'IDLE',
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: app.isOn ? const Color(0xFF22C55E) : const Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    app.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: textMain,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${app.baseKw.toStringAsFixed(2)} kW',
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: textMain,
                    ),
                  ),
                ],
              ),
              // Sparkline graph
              SizedBox(
                height: 24,
                width: double.infinity,
                child: CustomPaint(
                  painter: SparklinePainter(
                    data: app.sparkline,
                    color: app.isOn ? app.themeColor : const Color(0xFF64748B),
                  ),
                ),
              ),
              Text(
                app.runtimeStatus,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  color: textMuted,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ============================================================
// 3. TREEMAP VIEW WITH ENERGY SCORE (Page 12 Reference)
// ============================================================
// ============================================================
// 3. ATTRACTIVE SMART DEVICE LOAD CARDS (Office Load Center)
// ============================================================
class TreemapView extends StatefulWidget {
  final List<TrackedAppliance> appliances;
  final double energyScore;
  final int streakDays;
  final bool isDark;

  const TreemapView({
    super.key,
    required this.appliances,
    required this.energyScore,
    required this.streakDays,
    required this.isDark,
  });

  @override
  State<TreemapView> createState() => _TreemapViewState();
}

class _TreemapViewState extends State<TreemapView> with TickerProviderStateMixin {
  late final AnimationController _fanRotationController;
  late final AnimationController _waveController;

  // Local device toggles for interactive demonstration
  bool _laptopsOn = true;
  bool _fansOn = true;
  bool _lightsOn = true;

  @override
  void initState() {
    super.initState();
    _fanRotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _fanRotationController.dispose();
    _waveController.dispose();
    super.dispose();
  }

  void _showApplianceDetail(BuildContext context, String title, double kw, Color color, IconData icon, String subtitle, String amps, String voltageStr, String share) {
    showModalBottomSheet(
      context: context,
      backgroundColor: widget.isDark ? const Color(0xFF131D30) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: color.withValues(alpha: 0.4)),
                    ),
                    child: Icon(icon, color: color, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: GoogleFonts.inter(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: widget.isDark ? Colors.white : const Color(0xFF0F172A),
                          ),
                        ),
                        Text(
                          subtitle,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: widget.isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      share,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: color,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _buildDetailStat('ACTIVE POWER', '${kw.toStringAsFixed(2)} kW', color),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildDetailStat('CURRENT DRAW', amps, widget.isDark ? Colors.white : const Color(0xFF0F172A)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildDetailStat('VOLTAGE', voltageStr, widget.isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569)),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: color,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: Text('Done', style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 14)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDetailStat(String label, String value, Color valueColor) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: widget.isDark ? const Color(0xFF0B111E) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: widget.isDark ? const Color(0xFF1E2D48) : const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: widget.isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PowerAnalyzerProvider>();
    final telemetry = provider.latest;

    final liveCurrent = telemetry.currentR > 0 ? telemetry.currentR : 5.18;
    final liveVoltage = telemetry.voltageR > 0 ? telemetry.voltageR : 233.3;
    final liveKw = telemetry.realPowerR > 0 ? (telemetry.realPowerR / 1000.0) : 1.16;

    // Divide live current and live power equally into three for the 3 device components
    final deviceCurrent = liveCurrent / 3.0;
    final deviceCurrentStr = '${deviceCurrent.toStringAsFixed(2)} A';
    final deviceKw = liveKw / 3.0;
    final voltageStr = '${liveVoltage.toStringAsFixed(1)} V';

    final laptops = widget.appliances.firstWhere((a) => a.id == 'laptops', orElse: () => widget.appliances[0]);
    final fans = widget.appliances.firstWhere((a) => a.id == 'fans', orElse: () => widget.appliances.length > 1 ? widget.appliances[1] : widget.appliances[0]);
    final lights = widget.appliances.firstWhere((a) => a.id == 'lights', orElse: () => widget.appliances.length > 2 ? widget.appliances[2] : widget.appliances[0]);

    final isDark = widget.isDark;

    final cardBg = isDark ? const Color(0xFF131D30) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF1E2D48) : const Color(0xFFE2E8F0);
    final textMain = isDark ? Colors.white : const Color(0xFF0F172A);
    final textMuted = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. TOP SUMMARY CARD: Total Office Load & Proportional Segmented Split Bar
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: cardBorder, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: isDark ? Colors.black.withValues(alpha: 0.3) : const Color(0xFF0F172A).withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFF10B981),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'TOTAL OFFICE LOAD',
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                              color: textMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            liveKw.toStringAsFixed(2),
                            style: GoogleFonts.inter(
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                              color: textMain,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'kW',
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: textMuted,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            '·  ${liveCurrent.toStringAsFixed(2)} A',
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF38E1B0),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  // Energy Score & Streak Badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.bolt, color: Color(0xFFF59E0B), size: 15),
                        const SizedBox(width: 4),
                        Text(
                          'Score ${widget.energyScore.toInt()}',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFFD97706),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text('·', style: TextStyle(color: textMuted)),
                        const SizedBox(width: 6),
                        Text(
                          '🔥 ${widget.streakDays}d',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : const Color(0xFF0F172A),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Proportional Multi-Segment Colored Split Bar (Divided into 3)
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  height: 10,
                  child: Row(
                    children: [
                      Expanded(
                        flex: 1,
                        child: Container(
                          color: const Color(0xFF10B981), // Laptops (33%)
                        ),
                      ),
                      const SizedBox(width: 2),
                      Expanded(
                        flex: 1,
                        child: Container(
                          color: const Color(0xFF3B82F6), // Fans (33%)
                        ),
                      ),
                      const SizedBox(width: 2),
                      Expanded(
                        flex: 1,
                        child: Container(
                          color: const Color(0xFFF59E0B), // Lights (33%)
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Legend
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildLegendItem('Laptops ($deviceCurrentStr)', const Color(0xFF10B981), textMuted),
                  _buildLegendItem('Fans ($deviceCurrentStr)', const Color(0xFF3B82F6), textMuted),
                  _buildLegendItem('Lights ($deviceCurrentStr)', const Color(0xFFF59E0B), textMuted),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 2. HERO CARD 1: Laptops, PCs & Workstation Chargers (1/3 live current)
        _buildHeroDeviceCard(
          title: laptops.name,
          subtitle: 'Workstations, Monitors & Charging Hubs',
          kw: _laptopsOn ? deviceKw : 0.0,
          amps: _laptopsOn ? deviceCurrentStr : '0.00 A',
          voltageStr: voltageStr,
          share: '33% Share',
          color: const Color(0xFF10B981),
          icon: Icons.laptop_mac_rounded,
          isOn: _laptopsOn,
          onToggle: () => setState(() => _laptopsOn = !_laptopsOn),
          onTap: () => _showApplianceDetail(context, laptops.name, deviceKw, const Color(0xFF10B981), Icons.laptop_mac_rounded, 'Workstations & Chargers', deviceCurrentStr, voltageStr, '33% Share'),
          isDark: isDark,
          cardBg: cardBg,
          cardBorder: cardBorder,
          textMain: textMain,
          textMuted: textMuted,
          sparkline: [0.72, 0.78, 0.81, 0.79, 0.83, 0.80, 0.84, 0.80],
        ),
        const SizedBox(height: 12),

        // 3. ROW OF 2 CARDS: Ceiling Fans (Blue) & LED Tube Lights (Amber) (1/3 live current each)
        Row(
          children: [
            // Card 2: Ceiling Fans (33%)
            Expanded(
              child: _buildCompactDeviceCard(
                title: 'Ceiling Fans',
                subtitle: '4 Units · Speed 4',
                kw: _fansOn ? deviceKw : 0.0,
                amps: _fansOn ? deviceCurrentStr : '0.00 A',
                share: '33%',
                color: const Color(0xFF3B82F6),
                icon: Icons.wind_power_rounded,
                isOn: _fansOn,
                onToggle: () => setState(() => _fansOn = !_fansOn),
                onTap: () => _showApplianceDetail(context, fans.name, deviceKw, const Color(0xFF3B82F6), Icons.wind_power_rounded, '4 Speed Units Active', deviceCurrentStr, voltageStr, '33% Share'),
                isDark: isDark,
                cardBg: cardBg,
                cardBorder: cardBorder,
                textMain: textMain,
                textMuted: textMuted,
                isAnimatedIcon: true,
                rotationController: _fanRotationController,
              ),
            ),
            const SizedBox(width: 12),

            // Card 3: LED Tube Lights (33%)
            Expanded(
              child: _buildCompactDeviceCard(
                title: 'Tube Lights',
                subtitle: '8 Fixtures · 100%',
                kw: _lightsOn ? deviceKw : 0.0,
                amps: _lightsOn ? deviceCurrentStr : '0.00 A',
                share: '33%',
                color: const Color(0xFFF59E0B),
                icon: Icons.lightbulb_rounded,
                isOn: _lightsOn,
                onToggle: () => setState(() => _lightsOn = !_lightsOn),
                onTap: () => _showApplianceDetail(context, lights.name, deviceKw, const Color(0xFFF59E0B), Icons.lightbulb_rounded, '8 High-Efficiency Tubes', deviceCurrentStr, voltageStr, '33% Share'),
                isDark: isDark,
                cardBg: cardBg,
                cardBorder: cardBorder,
                textMain: textMain,
                textMuted: textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildLegendItem(String label, Color color, Color textColor) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: textColor,
          ),
        ),
      ],
    );
  }

  /// Large Featured Hero Card for Laptops / PCs
  Widget _buildHeroDeviceCard({
    required String title,
    required String subtitle,
    required double kw,
    required String amps,
    required String voltageStr,
    required String share,
    required Color color,
    required IconData icon,
    required bool isOn,
    required VoidCallback onToggle,
    required VoidCallback onTap,
    required bool isDark,
    required Color cardBg,
    required Color cardBorder,
    required Color textMain,
    required Color textMuted,
    required List<double> sparkline,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isOn ? color.withValues(alpha: isDark ? 0.4 : 0.3) : cardBorder,
            width: 1.3,
          ),
          boxShadow: [
            BoxShadow(
              color: (isOn ? color : Colors.black).withValues(alpha: isDark ? 0.12 : 0.04),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Icon + Title + Status Switch
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: color.withValues(alpha: 0.35)),
                  ),
                  child: Icon(icon, color: color, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: textMain,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              share,
                              style: GoogleFonts.inter(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                color: color,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          color: textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                // Toggle Switch
                Switch.adaptive(
                  value: isOn,
                  activeThumbColor: color,
                  activeTrackColor: color.withValues(alpha: 0.35),
                  onChanged: (_) => onToggle(),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Middle: Power Display + Live Sparkline
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'REAL-TIME POWER',
                      style: GoogleFonts.inter(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          isOn ? kw.toStringAsFixed(2) : '0.00',
                          style: GoogleFonts.inter(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: isOn ? color : textMuted,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'kW',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                // Sparkline Micro Chart
                SizedBox(
                  width: 120,
                  height: 36,
                  child: CustomPaint(
                    painter: SparklinePainter(
                      data: isOn ? sparkline : [0, 0, 0, 0],
                      color: isOn ? color : textMuted,
                      isFilled: true,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Bottom Sub-metrics row: Current · Voltage · Status
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF0B111E) : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: cardBorder, width: 0.8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildSubMetric('CURRENT', isOn ? amps : '0.00 A', textMain, textMuted),
                  _buildDivider(cardBorder),
                  _buildSubMetric('VOLTAGE', voltageStr, textMain, textMuted),
                  _buildDivider(cardBorder),
                  _buildSubMetric('STATUS', isOn ? 'ACTIVE' : 'IDLE', isOn ? color : textMuted, textMuted),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Compact Grid Card for Ceiling Fans & LED Lights
  Widget _buildCompactDeviceCard({
    required String title,
    required String subtitle,
    required double kw,
    required String amps,
    required String share,
    required Color color,
    required IconData icon,
    required bool isOn,
    required VoidCallback onToggle,
    required VoidCallback onTap,
    required bool isDark,
    required Color cardBg,
    required Color cardBorder,
    required Color textMain,
    required Color textMuted,
    bool isAnimatedIcon = false,
    AnimationController? rotationController,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isOn ? color.withValues(alpha: isDark ? 0.4 : 0.3) : cardBorder,
            width: 1.3,
          ),
          boxShadow: [
            BoxShadow(
              color: (isOn ? color : Colors.black).withValues(alpha: isDark ? 0.10 : 0.03),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Top Row: Icon + Toggle
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: color.withValues(alpha: 0.3)),
                  ),
                  child: Center(
                    child: isAnimatedIcon && rotationController != null && isOn
                        ? RotationTransition(
                            turns: rotationController,
                            child: Icon(icon, color: color, size: 20),
                          )
                        : Icon(icon, color: color, size: 20),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    share,
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Device Name & Subtitle
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: textMain,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 10.5,
                    color: textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Power Draw & Amps
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isOn ? '${kw.toStringAsFixed(2)} kW' : '0.00 kW',
                      style: GoogleFonts.inter(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: isOn ? color : textMuted,
                      ),
                    ),
                    Text(
                      isOn ? amps : '0.00 A',
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: textMuted,
                      ),
                    ),
                  ],
                ),
                GestureDetector(
                  onTap: onToggle,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: isOn ? color.withValues(alpha: 0.18) : cardBorder,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      isOn ? 'ON' : 'OFF',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: isOn ? color : textMuted,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubMetric(String label, String value, Color valueColor, Color labelColor) {
    return Column(
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 8.5,
            fontWeight: FontWeight.w700,
            color: labelColor,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: valueColor,
          ),
        ),
      ],
    );
  }

  Widget _buildDivider(Color borderColor) {
    return Container(
      width: 1,
      height: 20,
      color: borderColor,
    );
  }
}

// ============================================================
// 4. INTERACTIVE PHYSICS BUBBLES VIEW (Page 9 Reference)
// ============================================================
class PhysicsBubblesView extends StatefulWidget {
  final List<TrackedAppliance> appliances;
  final bool isDark;

  const PhysicsBubblesView({
    super.key,
    required this.appliances,
    required this.isDark,
  });

  @override
  State<PhysicsBubblesView> createState() => _PhysicsBubblesViewState();
}

class _PhysicsBubblesViewState extends State<PhysicsBubblesView> {
  Offset _dragOffset = Offset.zero;

  @override
  Widget build(BuildContext context) {
    final textMuted = widget.isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return Column(
      children: [
        Text(
          'Size = power draw · drag a bubble, physics keeps them apart',
          style: GoogleFonts.inter(fontSize: 12, color: textMuted),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 380,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                top: 70,
                left: 60,
                child: _buildBubble('Washing Machine', '0.40 kW', 110, const Color(0xFF22C55E)),
              ),
              Positioned(
                top: 40,
                left: 110,
                child: _buildBubble('Television', '0.18 kW', 90, const Color(0xFF0284C7)),
              ),
              Positioned(
                top: 50,
                right: 90,
                child: _buildBubble('Water Heater', '0.62 kW', 120, const Color(0xFFF97316)),
              ),
              Positioned(
                bottom: 80,
                right: 70,
                child: _buildBubble('Oven', '0.50 kW', 105, const Color(0xFF14B8A6)),
              ),
              Positioned(
                bottom: 60,
                left: 90,
                child: _buildBubble('Refrigerator', '0.14 kW', 80, const Color(0xFF64748B)),
              ),
              Positioned(
                child: Transform.translate(
                  offset: _dragOffset,
                  child: GestureDetector(
                    onPanUpdate: (details) {
                      setState(() {
                        _dragOffset += details.delta;
                      });
                    },
                    onPanEnd: (_) {
                      setState(() {
                        _dragOffset = Offset.zero;
                      });
                    },
                    child: Container(
                      width: 170,
                      height: 170,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFFEA580C),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFEA580C).withValues(alpha: 0.4),
                            blurRadius: 16,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.keyboard_arrow_up, color: Colors.white, size: 16),
                          const SizedBox(height: 4),
                          Text(
                            'Air Conditioner',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '1.10 kW',
                            style: GoogleFonts.inter(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBubble(String name, String kw, double size, Color color) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.85),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            name,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          Text(
            kw,
            style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 5. POWER TREND CURVE & RANKED LIST (Page 13 Reference)
// ============================================================
class PowerTrendRankedListView extends StatelessWidget {
  final List<TrackedAppliance> appliances;
  final bool isDark;

  const PowerTrendRankedListView({
    super.key,
    required this.appliances,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final cardBg = isDark ? const Color(0xFF131D30) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF1E2D48) : const Color(0xFFE2E8F0);
    final textMain = isDark ? Colors.white : const Color(0xFF0F172A);
    final textMuted = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'LAST 30 MINUTES',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.8,
                      color: textMuted,
                    ),
                  ),
                  Text(
                    'washer started at 2:14p',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: const Color(0xFF38E1B0),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 80,
                width: double.infinity,
                child: CustomPaint(
                  painter: SparklinePainter(
                    data: const [1.2, 1.2, 1.3, 1.8, 2.1, 2.05, 2.36, 2.36, 2.36],
                    color: const Color(0xFF38E1B0),
                    isFilled: true,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('2:10p', style: GoogleFonts.inter(fontSize: 10, color: textMuted)),
                  Text('now', style: GoogleFonts.inter(fontSize: 10, color: textMuted)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Ranked by draw',
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: textMain,
              ),
            ),
            Text(
              '₹18.40 today',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF38E1B0),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: appliances.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final app = appliances[index];
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: cardBorder),
              ),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: app.themeColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          app.name,
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: textMain,
                          ),
                        ),
                        Text(
                          app.runtimeStatus,
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${app.baseKw.toStringAsFixed(2)} kW',
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: textMain,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
