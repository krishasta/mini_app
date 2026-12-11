import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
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

    final cardBg = isDark ? const Color(0xFF2A2E34) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF33383F) : const Color(0xFFEDEDED);
    final textMain = isDark ? Colors.white : const Color(0xFF2A2E34);

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppTheme.neuRaised,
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
                    style: GoogleFonts.nunito(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: isDark ? textMain : const Color(0xFF33383F),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF6CCBAE).withValues(alpha: 0.15)
                      : const Color(0xFF4FAE95).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  "RMS AMPS",
                  style: GoogleFonts.nunito(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: isDark ? const Color(0xFF6CCBAE) : const Color(0xFF3F9A84),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF2A2E34) : const Color(0xFFECEEF2),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? const Color(0xFF33383F) : const Color(0xFFEDEDED),
                  width: 1.0,
                ),
                boxShadow: AppTheme.neuRaised,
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
    final gridColor = isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFEDEDED);
    final axisTextColor = isDark ? const Color(0xFF9EA1A8) : const Color(0xFF707277);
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
          ? (isDark ? const Color(0xFFEC9A64) : const Color(0xFFD98352))
          : (isDark ? const Color(0xFF7CC4DC) : const Color(0xFF5F8CDB));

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
                color: isDark ? Colors.white : const Color(0xFF2A2E34),
              ),
            ),
            TextSpan(
              text: "${phase.toStringAsFixed(0)}°",
              style: GoogleFonts.robotoMono(
                fontSize: 8.0,
                fontWeight: FontWeight.w600,
                color: isDark ? const Color(0xFF9EA1A8) : const Color(0xFF707277),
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
        style: GoogleFonts.nunito(
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          color: isDark ? const Color(0xFFD0D4DC) : const Color(0xFF33383F),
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
