import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/power_data.dart';
import '../providers/power_analyzer_provider.dart';

class HarmonicsChartView extends StatelessWidget {
  const HarmonicsChartView({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PowerAnalyzerProvider>();
    final isDark = provider.isDarkMode;
    final data = provider.latest;

    final cardBg = isDark ? const Color(0xFF131D30) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF1E2D48) : const Color(0xFFE2E8F0);
    final textMain = isDark ? Colors.white : const Color(0xFF0F172A);

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cardBorder, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    "CURRENT HARMONIC SPECTRUM (I1 – I15)",
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: isDark ? textMain : const Color(0xFF1E293B),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF38E1B0).withValues(alpha: 0.15)
                      : const Color(0xFF0D9488).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  "RMS AMPS",
                  style: GoogleFonts.inter(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: isDark ? const Color(0xFF38E1B0) : const Color(0xFF0F766E),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF0B111E) : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark ? const Color(0xFF1A263C) : const Color(0xFFE2E8F0),
                  width: 1.0,
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: CustomPaint(
                painter: HarmonicsPainter(harmonics: data.harmonics, isDark: isDark),
                child: Container(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class HarmonicsPainter extends CustomPainter {
  final Map<int, HarmonicVector> harmonics;
  final bool isDark;
  static const orders = [1, 3, 5, 7, 9, 11, 13, 15];

  HarmonicsPainter({required this.harmonics, this.isDark = true});

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final leftMargin = 38.0;
    final bottomMargin = 22.0;
    final topMargin = 20.0;
    final rightMargin = 8.0;

    final plotWidth = size.width - leftMargin - rightMargin;
    final plotHeight = size.height - topMargin - bottomMargin;
    final plotBottom = size.height - bottomMargin;

    // Find max magnitude
    double maxMag = 0.5;
    for (final h in orders) {
      final mag = harmonics[h]?.magnitude ?? 0.0;
      if (mag > maxMag) maxMag = mag;
    }
    final yMax = maxMag * 1.30;

    // Grid lines & Y-axis labels (RMS Amps)
    final gridColor = isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFE2E8F0);
    final axisTextColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1.0;

    for (int i = 0; i <= 3; i++) {
      final y = plotBottom - (plotHeight * (i / 3.0));
      canvas.drawLine(Offset(leftMargin, y), Offset(size.width - rightMargin, y), gridPaint);

      final val = yMax * (i / 3.0);
      final ySpan = TextSpan(
        text: val.toStringAsFixed(2),
        style: GoogleFonts.robotoMono(
          fontSize: 8.5,
          fontWeight: FontWeight.w600,
          color: axisTextColor,
        ),
      );
      final yPainter = TextPainter(text: ySpan, textDirection: TextDirection.ltr)..layout();
      yPainter.paint(canvas, Offset(leftMargin - yPainter.width - 6, y - 5));
    }

    // Bars
    final numBars = orders.length;
    final slotWidth = plotWidth / numBars;
    final barWidth = math.min(slotWidth * 0.62, 34.0);

    for (int i = 0; i < numBars; i++) {
      final order = orders[i];
      final vec = harmonics[order] ?? HarmonicVector(order: order, magnitude: 0.0, phaseDeg: 0.0);
      final mag = vec.magnitude;
      final phase = vec.phaseDeg;

      final barH = (mag / yMax * plotHeight).clamp(0.0, plotHeight);
      final barX = leftMargin + (i * slotWidth) + (slotWidth - barWidth) / 2.0;
      final barY = plotBottom - barH;

      final barColor = order == 1
          ? (isDark ? const Color(0xFFFF8A3D) : const Color(0xFFEA580C))
          : (isDark ? const Color(0xFF00E5FF) : const Color(0xFF2563EB));

      final barRect = Rect.fromLTWH(barX, barY, barWidth, barH);
      final rrect = RRect.fromRectAndCorners(
        barRect,
        topLeft: const Radius.circular(5),
        topRight: const Radius.circular(5),
      );

      final barPaint = Paint()..color = barColor;
      canvas.drawRRect(rrect, barPaint);

      // Value annotation on top of bar
      if (mag > 0.001) {
        final valSpan = TextSpan(
          children: [
            TextSpan(
              text: "${mag.toStringAsFixed(2)}A\n",
              style: GoogleFonts.robotoMono(
                fontSize: 8.5,
                fontWeight: FontWeight.w800,
                color: isDark ? Colors.white : const Color(0xFF0F172A),
              ),
            ),
            TextSpan(
              text: "${phase.toStringAsFixed(0)}°",
              style: GoogleFonts.robotoMono(
                fontSize: 8.0,
                fontWeight: FontWeight.w600,
                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
              ),
            ),
          ],
        );
        final valPainter = TextPainter(text: valSpan, textAlign: TextAlign.center, textDirection: TextDirection.ltr)..layout();
        valPainter.paint(canvas, Offset(barX + (barWidth - valPainter.width) / 2.0, math.max(0.0, barY - valPainter.height - 3)));
      }

      // X-Axis Order label (1st, 3rd, 5th...)
      final suffix = order == 1 ? "st" : (order == 3 ? "rd" : "th");
      final xSpan = TextSpan(
        text: "$order$suffix",
        style: GoogleFonts.inter(
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF1E293B),
        ),
      );
      final xPainter = TextPainter(text: xSpan, textDirection: TextDirection.ltr)..layout();
      xPainter.paint(canvas, Offset(barX + (barWidth - xPainter.width) / 2.0, plotBottom + 4));
    }
  }

  @override
  bool shouldRepaint(covariant HarmonicsPainter oldDelegate) =>
      oldDelegate.isDark != isDark || oldDelegate.harmonics != harmonics;
}
