import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/power_data.dart';
import '../providers/power_analyzer_provider.dart';
import '../theme/app_theme.dart';

class PowerTrendChartView extends StatelessWidget {
  const PowerTrendChartView({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PowerAnalyzerProvider>();
    final isDark = provider.isDarkMode;
    final history = provider.history;

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.getCardBg(isDark),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.getBorder(isDark), width: 0.8),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: const Color(0xFF0F172A).withAlpha(8),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            "LIVE POWER HISTORY (P / Q / S)",
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppTheme.getTextMuted(isDark),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: CustomPaint(
              painter: PowerHistoryPainter(history: history, isDark: isDark),
              child: Container(),
            ),
          ),
        ],
      ),
    );
  }
}

class PowerHistoryPainter extends CustomPainter {
  final List<PowerTelemetry> history;
  final bool isDark;

  PowerHistoryPainter({required this.history, this.isDark = true});

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final leftMargin = 38.0;
    final bottomMargin = 20.0;
    final topMargin = 24.0;
    final rightMargin = 10.0;

    final plotWidth = size.width - leftMargin - rightMargin;
    final plotHeight = size.height - topMargin - bottomMargin;
    final plotBottom = size.height - bottomMargin;

    // Draw Legend at top right
    _drawLegend(canvas, size.width - rightMargin);

    // Find max power in history
    double maxPwr = 100.0;
    for (final item in history) {
      maxPwr = math.max(maxPwr, item.realPowerR);
      maxPwr = math.max(maxPwr, item.reactivePowerR.abs());
      maxPwr = math.max(maxPwr, item.apparentPowerR);
    }
    final yMax = maxPwr * 1.25;

    // Grid lines & Y-axis labels
    final gridColor = isDark ? Colors.white.withAlpha(40) : const Color(0xFFE2E8F0);
    final axisTextColor = isDark ? Colors.white70 : const Color(0xFF64748B);
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 0.8;

    for (int i = 0; i <= 3; i++) {
      final y = plotBottom - (plotHeight * (i / 3.0));
      canvas.drawLine(Offset(leftMargin, y), Offset(size.width - rightMargin, y), gridPaint);

      final val = yMax * (i / 3.0);
      final ySpan = TextSpan(
        text: val.toStringAsFixed(0),
        style: GoogleFonts.robotoMono(fontSize: 8.5, color: axisTextColor),
      );
      final yPainter = TextPainter(text: ySpan, textDirection: TextDirection.ltr)..layout();
      yPainter.paint(canvas, Offset(leftMargin - yPainter.width - 4, y - 5));
    }

    // Y Axis label
    final yLabelSpan = TextSpan(
      text: "Power",
      style: GoogleFonts.inter(fontSize: 9, color: axisTextColor),
    );
    final yLabelPainter = TextPainter(text: yLabelSpan, textDirection: TextDirection.ltr)..layout();
    yLabelPainter.paint(canvas, Offset(leftMargin, 2));

    if (history.isEmpty) return;

    // Plot P, Q, S lines
    final n = history.length;
    final pPoints = <Offset>[];
    final qPoints = <Offset>[];
    final sPoints = <Offset>[];

    for (int i = 0; i < n; i++) {
      final x = leftMargin + (n > 1 ? (i / (n - 1) * plotWidth) : 0.0);
      final item = history[i];

      final yP = plotBottom - (item.realPowerR / yMax * plotHeight).clamp(0.0, plotHeight);
      final yQ = plotBottom - (item.reactivePowerR.abs() / yMax * plotHeight).clamp(0.0, plotHeight);
      final yS = plotBottom - (item.apparentPowerR / yMax * plotHeight).clamp(0.0, plotHeight);

      pPoints.add(Offset(x, yP));
      qPoints.add(Offset(x, yQ));
      sPoints.add(Offset(x, yS));
    }

    // P (W) - Red
    _drawSeries(canvas, pPoints, AppTheme.rColor);
    // Q (VAR) - Yellow
    _drawSeries(canvas, qPoints, isDark ? AppTheme.yellow : const Color(0xFFD97706));
    // S (VA) - Blue Accent
    _drawSeries(canvas, sPoints, AppTheme.blueAccent);
  }

  void _drawSeries(Canvas canvas, List<Offset> points, Color color) {
    if (points.length < 2) return;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, paint);
  }

  void _drawLegend(Canvas canvas, double rightX) {
    final items = [
      ("P (W)", AppTheme.rColor),
      ("Q (VAR)", isDark ? AppTheme.yellow : const Color(0xFFD97706)),
      ("S (VA)", AppTheme.blueAccent),
    ];

    double currX = rightX;
    final textColor = isDark ? Colors.white : const Color(0xFF334155);

    for (final item in items.reversed) {
      final textSpan = TextSpan(
        text: item.$1,
        style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.w600, color: textColor),
      );
      final textPainter = TextPainter(text: textSpan, textDirection: TextDirection.ltr)..layout();

      final textX = currX - textPainter.width;
      textPainter.paint(canvas, Offset(textX, 4));

      final lineX2 = textX - 4;
      final lineX1 = lineX2 - 12;
      canvas.drawLine(Offset(lineX1, 8), Offset(lineX2, 8), Paint()..color = item.$2..strokeWidth = 2.0);

      currX = lineX1 - 10;
    }
  }

  @override
  bool shouldRepaint(covariant PowerHistoryPainter oldDelegate) =>
      oldDelegate.isDark != isDark || oldDelegate.history != history;
}
