import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/power_analyzer_provider.dart';
import '../services/mqtt_service.dart';
import '../models/power_data.dart';

// ─── Color Palette ───────────────────────────────────────────────────────────
const _cBg = Color(0xFF2A2E34);
const _cCard = Color(0xFF2A2E34);
const _cBorder = Color(0xFF3E434B);
const _cCyan = Color(0xFF6CCBAE);
const _cVoltage = Color(0xFFFFFFFF);
const _cCurrent = Color(0xFF7CC4DC);
const _cActivePower = Color(0xFF6BC596);
const _cReactive = Color(0xFF6E9EEB);
const _cWarning = Color(0xFFF0C766);
const _cCritical = Color(0xFFE57373);
const _cText = Color(0xFFF2F2F2);
const _cMuted = Color(0xFF9EA1A8);

// ─── Helper: health → color ───────────────────────────────────────────────────
Color _healthColor(PowerHealthStatus s) {
  switch (s) {
    case PowerHealthStatus.optimal:
      return _cActivePower;
    case PowerHealthStatus.warning:
      return _cWarning;
    case PowerHealthStatus.critical:
      return _cCritical;
  }
}

// ─── Voltage Dial CustomPainter ───────────────────────────────────────────────
class _VoltageDial extends CustomPainter {
  final double voltage;
  final double minV;
  final double maxV;

  const _VoltageDial({
    required this.voltage,
    this.minV = 180.0,
    this.maxV = 260.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 12;

    const startAngle = math.pi * 0.75;
    const sweepFull = math.pi * 1.5;
    final fraction = ((voltage - minV) / (maxV - minV)).clamp(0.0, 1.0);
    final sweepArc = sweepFull * fraction;

    // Track ring (dim)
    final trackPaint = Paint()
      ..color = _cBorder
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepFull,
      false,
      trackPaint,
    );

    // Active arc – glowing cyan
    if (fraction > 0) {
      final glowPaint = Paint()
        ..color = _cCyan.withValues(alpha: 0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 18
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepArc,
        false,
        glowPaint,
      );

      final arcPaint = Paint()
        ..color = _cCyan
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepArc,
        false,
        arcPaint,
      );
    }

    // Tick marks
    final tickPaint = Paint()
      ..color = _cBorder
      ..strokeWidth = 1.5;
    for (int i = 0; i <= 10; i++) {
      final angle = startAngle + (sweepFull * i / 10);
      final inner = radius - 14;
      final outer = radius - 6;
      canvas.drawLine(
        Offset(center.dx + inner * math.cos(angle), center.dy + inner * math.sin(angle)),
        Offset(center.dx + outer * math.cos(angle), center.dy + outer * math.sin(angle)),
        tickPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_VoltageDial old) => old.voltage != voltage;
}

// ─── Animated LIVE badge ──────────────────────────────────────────────────────
class _LiveBadge extends StatefulWidget {
  final bool isLive;
  const _LiveBadge({required this.isLive});

  @override
  State<_LiveBadge> createState() => _LiveBadgeState();
}

class _LiveBadgeState extends State<_LiveBadge> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
    _pulse = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dotColor = widget.isLive ? _cActivePower : _cMuted;
    return AnimatedBuilder(
      animation: _pulse,
      builder: (_, __) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: dotColor.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: dotColor.withValues(alpha: 0.4), width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Opacity(
              opacity: widget.isLive ? _pulse.value : 0.4,
              child: Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: dotColor,
                  boxShadow: widget.isLive
                      ? [BoxShadow(color: dotColor.withValues(alpha: 0.6), blurRadius: 6)]
                      : null,
                ),
              ),
            ),
            const SizedBox(width: 5),
            Text(
              widget.isLive ? 'LIVE' : 'OFFLINE',
              style: GoogleFonts.nunito(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: dotColor,
                letterSpacing: 0.8,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Metric Card (Row 1: 2-col) ───────────────────────────────────────────────
class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final Color valueColor;
  final PowerHealthStatus? health;

  const _MetricCard({
    required this.label,
    required this.value,
    required this.unit,
    required this.valueColor,
    this.health,
  });

  @override
  Widget build(BuildContext context) {
    final hColor = health != null ? _healthColor(health!) : valueColor;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: _cCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _cBorder, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: hColor,
                  boxShadow: [BoxShadow(color: hColor.withValues(alpha: 0.5), blurRadius: 6)],
                ),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: GoogleFonts.nunito(fontSize: 10.5, color: _cMuted, fontWeight: FontWeight.w500),
              ),
            ],
          ),
          const SizedBox(height: 10),
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: value,
                  style: GoogleFonts.nunito(
                    fontSize: 28,
                    fontWeight: FontWeight.w300,
                    color: valueColor,
                    letterSpacing: -0.5,
                  ),
                ),
                TextSpan(
                  text: ' $unit',
                  style: GoogleFonts.nunito(fontSize: 14, color: _cMuted, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Compact Card (Row 2: 3-col) ─────────────────────────────────────────────
class _CompactCard extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final PowerHealthStatus health;

  const _CompactCard({
    required this.label,
    required this.value,
    required this.unit,
    required this.health,
  });

  @override
  Widget build(BuildContext context) {
    final hColor = _healthColor(health);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: _cCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _cBorder, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.nunito(fontSize: 10.5, color: _cMuted, fontWeight: FontWeight.w500),
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: GoogleFonts.nunito(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: hColor,
            ),
          ),
          Text(
            unit,
            style: GoogleFonts.nunito(fontSize: 10.5, color: _cMuted),
          ),
        ],
      ),
    );
  }
}

// ─── Power Triangle bar row ───────────────────────────────────────────────────
class _PowerBar extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final Color color;
  final double fraction;

  const _PowerBar({
    required this.label,
    required this.value,
    required this.unit,
    required this.color,
    required this.fraction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: GoogleFonts.nunito(fontSize: 10.5, color: color, fontWeight: FontWeight.w600),
              ),
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: value,
                      style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w700, color: _cText),
                    ),
                    TextSpan(
                      text: ' $unit',
                      style: GoogleFonts.nunito(fontSize: 10.5, color: _cMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          LayoutBuilder(builder: (ctx, bc) {
            return Stack(
              children: [
                Container(
                  height: 6,
                  width: bc.maxWidth,
                  decoration: BoxDecoration(
                    color: _cBorder,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Container(
                  height: 6,
                  width: bc.maxWidth * fraction.clamp(0.0, 1.0),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(4),
                    boxShadow: [BoxShadow(color: color.withValues(alpha: 0.4), blurRadius: 6)],
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }
}

// ─── Main Screen ──────────────────────────────────────────────────────────────
class LiveMeterScreen extends StatelessWidget {
  const LiveMeterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PowerAnalyzerProvider>();
    final t = provider.latest;
    final status = provider.connectionStatus;
    final isLive = status == ConnectionStatus.connected || status == ConnectionStatus.simulating;

    final maxS = t.apparentPowerR > 0 ? t.apparentPowerR : 1.0;

    return Scaffold(
      backgroundColor: _cBg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── TOP BAR ──────────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 16),
                child: Row(
                  children: [
                    Text(
                      'Live Meter',
                      style: GoogleFonts.nunito(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: _cText,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(width: 10),
                    _LiveBadge(isLive: isLive),
                    const Spacer(),
                    _ConnectionChip(status: status),
                    const SizedBox(width: 8),
                    NeuPressable(
                      onTap: () => Navigator.of(context).pushNamed('/settings').catchError((_) {}),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: _cCard,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: _cBorder, width: 1),
                        ),
                        child: const Icon(Icons.settings_outlined, color: _cMuted, size: 20),
                      ),
                    ),
                  ],
                ),
              ),

              // ── VOLTAGE DIAL ─────────────────────────────────────────────
              Center(
                child: Container(
                  width: 230,
                  height: 230,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _cCard,
                    border: Border.all(color: _cBorder, width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: _cCyan.withValues(alpha: 0.08),
                        blurRadius: 32,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Arc dial
                      CustomPaint(
                        size: const Size(230, 230),
                        painter: _VoltageDial(voltage: t.voltageR),
                      ),
                      // Center content
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            t.voltageR.toStringAsFixed(1),
                            style: GoogleFonts.nunito(
                              fontSize: 44,
                              fontWeight: FontWeight.w300,
                              color: _cVoltage,
                              letterSpacing: -2,
                            ),
                          ),
                          Text(
                            'V RMS',
                            style: GoogleFonts.nunito(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: _cMuted,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // ── FREQ + LOAD CLASSIFICATION ────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: _cCyan.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: _cCyan.withValues(alpha: 0.3), width: 1),
                    ),
                    child: Text(
                      '${t.frequency.toStringAsFixed(2)} Hz',
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _cCyan,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      t.loadClassification,
                      style: GoogleFonts.nunito(
                        fontSize: 10.5,
                        color: _cMuted,
                        fontWeight: FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // ── ROW 1: Current + Active Power ─────────────────────────────
              Row(
                children: [
                  Expanded(
                    child: _MetricCard(
                      label: 'Current',
                      value: t.currentR.toStringAsFixed(2),
                      unit: 'A RMS',
                      valueColor: _cCurrent,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _MetricCard(
                      label: 'Active Power',
                      value: t.realPowerR < 1000
                          ? t.realPowerR.toStringAsFixed(1)
                          : '${(t.realPowerR / 1000).toStringAsFixed(2)} k',
                      unit: t.realPowerR < 1000 ? 'W' : 'kW',
                      valueColor: _cActivePower,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // ── ROW 2: PF | THD I% | Crest Factor ────────────────────────
              Row(
                children: [
                  Expanded(
                    child: _CompactCard(
                      label: 'Power Factor',
                      value: t.powerFactorR.abs().toStringAsFixed(2),
                      unit: 'PF',
                      health: t.powerFactorHealth,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _CompactCard(
                      label: 'THD I%',
                      value: t.thdCurrentR.toStringAsFixed(1),
                      unit: '%',
                      health: t.thdCurrentHealth,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _CompactCard(
                      label: 'Crest Factor',
                      value: t.crestFactorR.toStringAsFixed(2),
                      unit: 'CF',
                      health: t.crestFactorHealth,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // ── POWER TRIANGLE CARD ───────────────────────────────────────
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _cCard,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _cBorder, width: 1),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.timeline_rounded, color: _cMuted, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          'Power Triangle',
                          style: GoogleFonts.nunito(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _cMuted,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _PowerBar(
                      label: 'P  Active',
                      value: t.realPowerR.toStringAsFixed(1),
                      unit: 'W',
                      color: _cActivePower,
                      fraction: t.realPowerR / maxS,
                    ),
                    _PowerBar(
                      label: 'Q  Reactive',
                      value: t.reactivePowerR.abs().toStringAsFixed(1),
                      unit: 'VAR',
                      color: _cReactive,
                      fraction: t.reactivePowerR.abs() / maxS,
                    ),
                    _PowerBar(
                      label: 'S  Apparent',
                      value: t.apparentPowerR.toStringAsFixed(1),
                      unit: 'VA',
                      color: _cMuted,
                      fraction: 1.0,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // ── BOTTOM ROW: Energy + Phase Angle ─────────────────────────
              Row(
                children: [
                  Expanded(
                    child: _EnergyCard(kwh: provider.accumulatedEnergyKWh),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _PhaseAngleCard(telemetry: t),
                  ),
                ],
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Connection chip ─────────────────────────────────────────────────────────
class _ConnectionChip extends StatelessWidget {
  final ConnectionStatus status;
  const _ConnectionChip({required this.status});

  @override
  Widget build(BuildContext context) {
    Color chipColor;
    String label;
    switch (status) {
      case ConnectionStatus.connected:
        chipColor = _cActivePower;
        label = 'MQTT';
        break;
      case ConnectionStatus.simulating:
        chipColor = _cCyan;
        label = 'SIM';
        break;
      case ConnectionStatus.connecting:
      case ConnectionStatus.reconnecting:
        chipColor = _cWarning;
        label = 'CONNECTING';
        break;
      case ConnectionStatus.error:
        chipColor = _cCritical;
        label = 'ERROR';
        break;
      case ConnectionStatus.disconnected:
        chipColor = _cMuted;
        label = 'OFFLINE';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: chipColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: chipColor.withValues(alpha: 0.3), width: 1),
      ),
      child: Text(
        label,
        style: GoogleFonts.nunito(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: chipColor,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

// ─── Energy Today Card ───────────────────────────────────────────────────────
class _EnergyCard extends StatelessWidget {
  final double kwh;
  const _EnergyCard({required this.kwh});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _cBorder, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('⚡', style: TextStyle(fontSize: 14)),
              const SizedBox(width: 5),
              Text(
                'Energy Today',
                style: GoogleFonts.nunito(fontSize: 10.5, color: _cMuted, fontWeight: FontWeight.w500),
              ),
            ],
          ),
          const SizedBox(height: 10),
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: kwh.toStringAsFixed(3),
                  style: GoogleFonts.nunito(
                    fontSize: 28,
                    fontWeight: FontWeight.w300,
                    color: _cWarning,
                    letterSpacing: -0.5,
                  ),
                ),
                TextSpan(
                  text: ' kWh',
                  style: GoogleFonts.nunito(fontSize: 12, color: _cMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Phase Angle Card ────────────────────────────────────────────────────────
class _PhaseAngleCard extends StatelessWidget {
  final PowerTelemetry telemetry;
  const _PhaseAngleCard({required this.telemetry});

  @override
  Widget build(BuildContext context) {
    final angle = telemetry.phaseAngleR;
    final isLagging = angle < -1.0;
    final isLeading = angle > 1.0;
    final character = isLagging ? 'Lagging' : isLeading ? 'Leading' : 'Unity';
    final angleColor = isLagging ? _cReactive : isLeading ? _cCyan : _cActivePower;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _cBorder, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Phase Angle',
            style: GoogleFonts.nunito(fontSize: 10.5, color: _cMuted, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 10),
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: '${angle.abs().toStringAsFixed(1)}°',
                  style: GoogleFonts.nunito(
                    fontSize: 28,
                    fontWeight: FontWeight.w300,
                    color: angleColor,
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            character,
            style: GoogleFonts.nunito(fontSize: 10.5, color: angleColor, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
