import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/power_data.dart';
import '../providers/power_analyzer_provider.dart';

class OscilloscopeView extends StatelessWidget {
  const OscilloscopeView({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PowerAnalyzerProvider>();
    final data = provider.latest;
    final isDark = provider.isDarkMode;

    final cardBg = isDark ? const Color(0xFF131D30) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF1E2D48) : const Color(0xFFE2E8F0);
    final textMain = isDark ? Colors.white : const Color(0xFF1E293B);
    final scopeCanvasBg = isDark ? const Color(0xFF080D18) : const Color(0xFFF8FAFC);

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cardBorder, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black.withValues(alpha: 0.3) : const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Section Title
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              "OSCILLOSCOPE — RECONSTRUCTED CURRENT & VOLTAGE (4 CYCLES)",
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
                color: textMain,
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Main Scope Canvas & Cards
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: scopeCanvasBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark ? const Color(0xFF1A263C) : const Color(0xFFE2E8F0),
                  width: 1.0,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: CustomPaint(
                  painter: ScopePainter(telemetry: data, isDark: isDark),
                  child: Container(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ScopePainter extends CustomPainter {
  final PowerTelemetry telemetry;
  final bool isDark;

  ScopePainter({required this.telemetry, this.isDark = true});

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final freq = telemetry.frequency > 0 ? telemetry.frequency : 50.0;
    final vRms = telemetry.voltageR;
    final measuredRmsI = telemetry.currentR;

    // 1. Reconstruct current & voltage waveforms
    const numPoints = 600;
    final totalTime = 4.0 / freq; // 4 full cycles

    final iPoints = <Offset>[];
    final vPoints = <Offset>[];

    // Layout margins (leaving top headroom for header and cards)
    final plotLeft = size.width < 500 ? 32.0 : 45.0;
    final plotRight = size.width < 500 ? size.width - 32.0 : size.width - 45.0;
    final plotTop = size.height < 320 ? 80.0 : 105.0;
    final plotBottom = size.height - 24.0;
    final plotWidth = plotRight - plotLeft;
    final plotHeight = plotBottom - plotTop;
    final midY = plotTop + (plotHeight / 2.0);

    // Compute waveform samples
    double maxI = 0.5;
    double maxV = 50.0;

    final iValues = <double>[];
    final vValues = <double>[];

    for (int idx = 0; idx <= numPoints; idx++) {
      final t = (idx / numPoints) * totalTime;

      // i(t) from harmonics - cosine convention matching firmware DSP & mqttplot2.py
      double iVal = 0.0;
      for (final harm in telemetry.harmonics.values) {
        if (harm.magnitude > 0.0001) {
          final n = harm.order;
          final thetaRad = harm.phaseRad;
          iVal += harm.magnitude * math.sqrt(2) * math.cos(n * 2 * math.pi * freq * t + thetaRad);
        }
      }
      if (telemetry.harmonics.isEmpty && telemetry.currentR > 0) {
        iVal = telemetry.currentR * math.sqrt(2) * math.cos(2 * math.pi * freq * t);
      }

      // v(t) fundamental cosine at zero phase (IEC 61000-4-7 voltage reference origin)
      final vVal = vRms * math.sqrt(2) * math.cos(2 * math.pi * freq * t);

      iValues.add(iVal);
      vValues.add(vVal);

      if (iVal.abs() > maxI) maxI = iVal.abs();
      if (vVal.abs() > maxV) maxV = vVal.abs();
    }

    final reconRms = telemetry.reconstructedCurrentRms > 0 ? telemetry.reconstructedCurrentRms : measuredRmsI;

    // Scale factors
    final iLimit = maxI * 1.2;
    final vLimit = maxV * 1.2;

    for (int idx = 0; idx <= numPoints; idx++) {
      final x = plotLeft + (idx / numPoints) * plotWidth;
      final yI = midY - (iValues[idx] / iLimit * (plotHeight / 2.0));
      final yV = midY - (vValues[idx] / vLimit * (plotHeight / 2.0));

      iPoints.add(Offset(x, yI));
      vPoints.add(Offset(x, yV));
    }

    final currentColor = isDark ? const Color(0xFF38E1B0) : const Color(0xFF0D9488);
    final voltageColor = isDark ? const Color(0xFFFF2EC4) : const Color(0xFFD946EF);
    final gridMajorColor = isDark ? const Color(0xFF1E2D48) : const Color(0xFFCBD5E1);
    final gridMinorColor = isDark ? const Color(0xFF131D30) : const Color(0xFFE2E8F0);
    final textMainColor = isDark ? const Color(0xFFF1F5F9) : const Color(0xFF0F172A);
    final subtextColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final accentColor = isDark ? const Color(0xFFFFD166) : const Color(0xFFD97706);
    final panelBgColor = isDark ? const Color(0xFF0F1728) : Colors.white;

    // 2. Draw Scope Grid (major and minor)
    _drawGrid(
      canvas,
      plotLeft,
      plotRight,
      plotTop,
      plotBottom,
      midY,
      totalTime * 1000.0,
      iLimit,
      vLimit,
      size.width < 500,
      gridMajorColor,
      gridMinorColor,
      currentColor,
      voltageColor,
      subtextColor,
      textMainColor,
    );

    // 3. Draw Voltage Waveform (Magenta)
    _drawGlowTrace(canvas, vPoints, voltageColor, isDark ? [
      (6.0, 0.08),
      (3.5, 0.14),
      (1.6, 1.0),
    ] : [
      (4.0, 0.12),
      (2.0, 1.0),
    ]);

    // 4. Draw Current Waveform (Cyan/Teal)
    _drawGlowTrace(canvas, iPoints, currentColor, isDark ? [
      (7.0, 0.08),
      (4.5, 0.14),
      (2.2, 1.0),
    ] : [
      (5.0, 0.12),
      (2.4, 1.0),
    ]);

    // 5. Draw Top Header Text & Readout Boxes
    _drawHeaderAndCards(
      canvas,
      size,
      freq,
      reconRms,
      measuredRmsI,
      vRms,
      currentColor,
      voltageColor,
      textMainColor,
      subtextColor,
      accentColor,
      panelBgColor,
    );
  }

  void _drawGrid(
    Canvas canvas,
    double left,
    double right,
    double top,
    double bottom,
    double midY,
    double totalTimeMs,
    double iLimit,
    double vLimit,
    bool isCompact,
    Color gridMajorColor,
    Color gridMinorColor,
    Color currentColor,
    Color voltageColor,
    Color subtextColor,
    Color textMainColor,
  ) {
    final minorPaint = Paint()
      ..color = gridMinorColor
      ..strokeWidth = 0.6;

    final majorPaint = Paint()
      ..color = gridMajorColor
      ..strokeWidth = 1.0;

    const numX = 8;
    const numY = 6;

    final dx = (right - left) / numX;
    final dy = (bottom - top) / numY;

    // Vertical lines & Time (ms) ticks
    for (int i = 0; i <= numX; i++) {
      final x = left + i * dx;
      canvas.drawLine(Offset(x, top), Offset(x, bottom), i % 2 == 0 ? majorPaint : minorPaint);

      final tVal = (i / numX) * totalTimeMs;
      final tSpan = TextSpan(
        text: tVal.toStringAsFixed(0),
        style: GoogleFonts.robotoMono(
          fontSize: 8.5,
          fontWeight: FontWeight.w600,
          color: subtextColor,
        ),
      );
      final tPainter = TextPainter(text: tSpan, textDirection: TextDirection.ltr)..layout();
      tPainter.paint(canvas, Offset(x - tPainter.width / 2, bottom + 4));
    }

    // Horizontal lines & Center axis
    for (int j = 0; j <= numY; j++) {
      final y = top + j * dy;
      canvas.drawLine(Offset(left, y), Offset(right, y), j == numY / 2 ? majorPaint : minorPaint);
    }
    canvas.drawLine(Offset(left, midY), Offset(right, midY), Paint()..color = gridMajorColor..strokeWidth = 1.2);

    // Left Y Axis labels (Cyan/Teal Current)
    final iTopSpan = TextSpan(text: iLimit.toStringAsFixed(1), style: GoogleFonts.robotoMono(fontSize: 8.5, fontWeight: FontWeight.bold, color: currentColor));
    final iTopPainter = TextPainter(text: iTopSpan, textDirection: TextDirection.ltr)..layout();
    iTopPainter.paint(canvas, Offset(left - iTopPainter.width - 4, top - 2));

    final iMidSpan = TextSpan(text: "0", style: GoogleFonts.robotoMono(fontSize: 8.5, fontWeight: FontWeight.bold, color: currentColor));
    final iMidPainter = TextPainter(text: iMidSpan, textDirection: TextDirection.ltr)..layout();
    iMidPainter.paint(canvas, Offset(left - iMidPainter.width - 4, midY - 4));

    final iBotSpan = TextSpan(text: "-${iLimit.toStringAsFixed(1)}", style: GoogleFonts.robotoMono(fontSize: 8.5, fontWeight: FontWeight.bold, color: currentColor));
    final iBotPainter = TextPainter(text: iBotSpan, textDirection: TextDirection.ltr)..layout();
    iBotPainter.paint(canvas, Offset(left - iBotPainter.width - 4, bottom - 8));

    // Right Y Axis labels (Magenta Voltage)
    final vTopSpan = TextSpan(text: vLimit.toStringAsFixed(0), style: GoogleFonts.robotoMono(fontSize: 8.5, fontWeight: FontWeight.bold, color: voltageColor));
    final vTopPainter = TextPainter(text: vTopSpan, textDirection: TextDirection.ltr)..layout();
    vTopPainter.paint(canvas, Offset(right + 4, top - 2));

    final vMidSpan = TextSpan(text: "0", style: GoogleFonts.robotoMono(fontSize: 8.5, fontWeight: FontWeight.bold, color: voltageColor));
    final vMidPainter = TextPainter(text: vMidSpan, textDirection: TextDirection.ltr)..layout();
    vMidPainter.paint(canvas, Offset(right + 4, midY - 4));

    final vBotSpan = TextSpan(text: "-${vLimit.toStringAsFixed(0)}", style: GoogleFonts.robotoMono(fontSize: 8.5, fontWeight: FontWeight.bold, color: voltageColor));
    final vBotPainter = TextPainter(text: vBotSpan, textDirection: TextDirection.ltr)..layout();
    vBotPainter.paint(canvas, Offset(right + 4, bottom - 8));

    // Axis Labels
    if (!isCompact) {
      final xLabelSpan = TextSpan(text: "Time (ms)", style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.bold, color: textMainColor));
      final xLabelPainter = TextPainter(text: xLabelSpan, textDirection: TextDirection.ltr)..layout();
      xLabelPainter.paint(canvas, Offset((left + right - xLabelPainter.width) / 2, bottom + 12));
    }
  }

  void _drawGlowTrace(Canvas canvas, List<Offset> points, Color color, List<(double, double)> layers) {
    if (points.length < 2) return;

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }

    for (final layer in layers) {
      final lw = layer.$1;
      final alpha = layer.$2;
      final paint = Paint()
        ..color = color.withAlpha((alpha * 255).toInt())
        ..strokeWidth = lw
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(path, paint);
    }
  }

  void _drawHeaderAndCards(
    Canvas canvas,
    Size size,
    double freq,
    double reconRms,
    double measuredI,
    double vRms,
    Color currentColor,
    Color voltageColor,
    Color textMainColor,
    Color subtextColor,
    Color accentColor,
    Color panelBgColor,
  ) {
    final isUltraCompact = size.width < 420;
    final isCompact = size.width < 600;

    // 1. Top Title (Left)
    final titleSpan = TextSpan(
      text: isUltraCompact ? "LIVE WAVEFORM" : "CH1/CH2 LIVE WAVEFORM",
      style: GoogleFonts.robotoMono(
        fontSize: isCompact ? 10.0 : 12,
        fontWeight: FontWeight.bold,
        color: textMainColor,
      ),
    );
    final titlePainter = TextPainter(text: titleSpan, textDirection: TextDirection.ltr)..layout();
    titlePainter.paint(canvas, const Offset(10, 8));

    // 2. Frequency & THD Text (Right)
    final freqSpan = TextSpan(
      text: "${freq.toStringAsFixed(2)} Hz",
      style: GoogleFonts.robotoMono(
        fontSize: isCompact ? 10.5 : 13,
        fontWeight: FontWeight.bold,
        color: accentColor,
      ),
    );
    final freqPainter = TextPainter(text: freqSpan, textDirection: TextDirection.ltr)..layout();
    freqPainter.paint(canvas, Offset(size.width - freqPainter.width - 10, 8));

    final thdSpan = TextSpan(
      text: "THD-I ${telemetry.thdCurrentR.toStringAsFixed(1)}%  THD-V ${telemetry.thdVoltageR.toStringAsFixed(1)}%",
      style: GoogleFonts.robotoMono(
        fontSize: isCompact ? 7.5 : 9,
        fontWeight: FontWeight.w600,
        color: subtextColor,
      ),
    );
    final thdPainter = TextPainter(text: thdSpan, textDirection: TextDirection.ltr)..layout();
    thdPainter.paint(canvas, Offset(size.width - thdPainter.width - 10, isCompact ? 22 : 24));

    // 3. 3 Scope Readout Boxes (Current, Voltage, Power)
    if (size.height >= 260) {
      final cardY = isCompact ? 36.0 : 40.0;
      final cardW = (size.width - 24) / 3.0;
      final cardH = isCompact ? (isUltraCompact ? 40.0 : 38.0) : 46.0;
      final fontSize = isUltraCompact ? 6.5 : (isCompact ? 7.5 : 8.5);

      // Card 1: CH1 Current
      _drawBox(
        canvas: canvas,
        rect: Rect.fromLTWH(8, cardY, cardW - 4, cardH),
        color: currentColor,
        panelBg: panelBgColor,
        text: "● CH1 CURRENT\n${reconRms.toStringAsFixed(3)} A rms\nmeter: ${measuredI.toStringAsFixed(3)} A",
        fontSize: fontSize,
      );

      // Card 2: CH2 Voltage
      _drawBox(
        canvas: canvas,
        rect: Rect.fromLTWH(8 + cardW, cardY, cardW - 4, cardH),
        color: voltageColor,
        panelBg: panelBgColor,
        text: "● CH2 VOLTAGE\n${vRms.toStringAsFixed(2)} V rms\n(fundamental, phase ref)",
        fontSize: fontSize,
      );

      // Card 3: Power
      _drawBox(
        canvas: canvas,
        rect: Rect.fromLTWH(8 + (cardW * 2), cardY, cardW - 4, cardH),
        color: accentColor,
        panelBg: panelBgColor,
        text: "● POWER\nP ${telemetry.realPowerR.toStringAsFixed(1)}W Q ${telemetry.reactivePowerR.toStringAsFixed(1)}VAR\nPF ${telemetry.powerFactorR.toStringAsFixed(3)}",
        fontSize: fontSize,
      );
    }
  }

  void _drawBox({
    required Canvas canvas,
    required Rect rect,
    required Color color,
    required Color panelBg,
    required String text,
    required double fontSize,
  }) {
    final bgPaint = Paint()..color = panelBg;
    final borderPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(5));
    canvas.drawRRect(rrect, bgPaint);
    canvas.drawRRect(rrect, borderPaint);

    final span = TextSpan(
      text: text,
      style: GoogleFonts.robotoMono(
        fontSize: fontSize,
        fontWeight: FontWeight.w700,
        color: color,
        height: 1.15,
      ),
    );
    final painter = TextPainter(text: span, textDirection: TextDirection.ltr)..layout(maxWidth: rect.width - 4);
    painter.paint(canvas, Offset(rect.left + 3, rect.top + 2));
  }

  @override
  bool shouldRepaint(covariant ScopePainter oldDelegate) => true;
}
