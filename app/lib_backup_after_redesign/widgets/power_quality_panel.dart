import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/power_data.dart';
import '../providers/power_analyzer_provider.dart';
import '../theme/app_theme.dart';

class PowerQualityPanel extends StatelessWidget {
  const PowerQualityPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PowerAnalyzerProvider>();
    final telemetry = provider.latest;
    final alarms = provider.alarms;

    return Container(
      decoration: AppTheme.panelDecoration(
        borderColor: AppTheme.cardBorder,
        bgColor: AppTheme.surface,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.analytics_outlined, size: 18, color: AppTheme.ch1Current),
                    const SizedBox(width: 8),
                    Text(
                      "POWER QUALITY & DIAGNOSTICS",
                      style: GoogleFonts.nunito(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                        color: AppTheme.textMain,
                      ),
                    ),
                  ],
                ),
                // Energy Counter
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceLight,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: AppTheme.ch1Current.withAlpha(100)),
                    boxShadow: AppTheme.neuRaisedSm,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.bolt, size: 14, color: AppTheme.ch1Current),
                      const SizedBox(width: 4),
                      Text(
                        "ENERGY: ${provider.accumulatedEnergyKWh.toStringAsFixed(4)} kWh",
                        style: GoogleFonts.robotoMono(
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.ch1Current,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppTheme.cardBorder),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Inferred Load Classification Banner
                  _buildLoadClassificationCard(telemetry),
                  const SizedBox(height: 10),

                  // 2. Power Triangle & Grid Stats
                  _buildPowerTriangleRow(telemetry, provider),
                  const SizedBox(height: 10),

                  // 3. Standards Compliance Badges
                  _buildStandardsComplianceRow(telemetry),
                  const SizedBox(height: 10),

                  // 4. Live Anomaly & Alarm Event Log
                  _buildAlarmsList(provider, alarms),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadClassificationCard(PowerTelemetry telemetry) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF2A2E34),
        borderRadius: BorderRadius.circular(10),
        boxShadow: AppTheme.neuRaisedSm,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppTheme.ch1Current.withAlpha(30),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.precision_manufacturing, size: 18, color: AppTheme.ch1Current),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "INFERRED LOAD TYPE",
                  style: GoogleFonts.nunito(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                    color: AppTheme.textMuted,
                  ),
                ),
                Text(
                  telemetry.loadClassification,
                  style: GoogleFonts.robotoMono(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textMain,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: telemetry.powerFactorHealth == PowerHealthStatus.optimal
                  ? AppTheme.statusGreen.withAlpha(30)
                  : AppTheme.statusYellow.withAlpha(30),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                color: telemetry.powerFactorHealth == PowerHealthStatus.optimal
                    ? AppTheme.statusGreen
                    : AppTheme.statusYellow,
                width: 0.8,
              ),
            ),
            child: Text(
              telemetry.powerFactorType,
              style: GoogleFonts.robotoMono(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: telemetry.powerFactorHealth == PowerHealthStatus.optimal
                    ? AppTheme.statusGreen
                    : AppTheme.statusYellow,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPowerTriangleRow(PowerTelemetry telemetry, PowerAnalyzerProvider provider) {
    return Row(
      children: [
        // Real vs Reactive vs Apparent Power ratio
        Expanded(
          flex: 3,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.surfaceLight,
              borderRadius: BorderRadius.circular(10),
              boxShadow: AppTheme.neuRaisedSm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "POWER TRIANGLE (S² = P² + Q²)",
                  style: GoogleFonts.nunito(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textMuted,
                  ),
                ),
                const SizedBox(height: 6),
                _buildBarGauge(
                  label: "Active P",
                  value: "${telemetry.realPowerR.toStringAsFixed(1)} W",
                  pct: telemetry.apparentPowerR > 0 ? (telemetry.realPowerR / telemetry.apparentPowerR) : 1.0,
                  color: AppTheme.harmonicRed,
                ),
                const SizedBox(height: 4),
                _buildBarGauge(
                  label: "Reactive Q",
                  value: "${telemetry.reactivePowerR.toStringAsFixed(1)} VAR",
                  pct: telemetry.apparentPowerR > 0 ? (telemetry.reactivePowerR.abs() / telemetry.apparentPowerR) : 0.0,
                  color: AppTheme.phaseAccent,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),

        // Session Min/Max Stats
        Expanded(
          flex: 2,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.surfaceLight,
              borderRadius: BorderRadius.circular(10),
              boxShadow: AppTheme.neuRaisedSm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "SESSION EXTREMES",
                  style: GoogleFonts.nunito(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textMuted,
                  ),
                ),
                const SizedBox(height: 6),
                _buildStatLine("V Min/Max", "${provider.minVoltage.toStringAsFixed(0)} / ${provider.maxVoltage.toStringAsFixed(0)} V"),
                _buildStatLine("I Max", "${provider.maxCurrent.toStringAsFixed(2)} A"),
                _buildStatLine("P Peak", "${provider.peakPower.toStringAsFixed(0)} W"),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBarGauge({
    required String label,
    required String value,
    required double pct,
    required Color color,
  }) {
    final clampedPct = pct.clamp(0.0, 1.0);
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: GoogleFonts.robotoMono(fontSize: 10, color: AppTheme.textMuted)),
            Text(value, style: GoogleFonts.robotoMono(fontSize: 10, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
        const SizedBox(height: 2),
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LinearProgressIndicator(
            value: clampedPct,
            backgroundColor: const Color(0xFF2A2E34),
            valueColor: AlwaysStoppedAnimation<Color>(color),
            minHeight: 4,
          ),
        ),
      ],
    );
  }

  Widget _buildStatLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: GoogleFonts.robotoMono(fontSize: 9.5, color: AppTheme.textDim)),
          Text(value, style: GoogleFonts.robotoMono(fontSize: 10, fontWeight: FontWeight.w600, color: AppTheme.textMain)),
        ],
      ),
    );
  }

  Widget _buildStandardsComplianceRow(PowerTelemetry telemetry) {
    final isIeeeThdPass = telemetry.thdCurrentR <= 5.0;
    final isVoltagePass = telemetry.voltageR >= 215 && telemetry.voltageR <= 245;

    return Row(
      children: [
        Expanded(
          child: _buildBadge(
            title: "IEEE 519 THD",
            status: isIeeeThdPass ? "COMPLIANT (<5%)" : "EXCEEDED (${telemetry.thdCurrentR.toStringAsFixed(1)}%)",
            color: isIeeeThdPass ? AppTheme.statusGreen : AppTheme.statusRed,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildBadge(
            title: "GRID VOLTAGE",
            status: isVoltagePass ? "NOMINAL (±6%)" : "SAG/SWELL ALERT",
            color: isVoltagePass ? AppTheme.statusGreen : AppTheme.statusYellow,
          ),
        ),
      ],
    );
  }

  Widget _buildBadge({
    required String title,
    required String status,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withAlpha(20),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withAlpha(100), width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: GoogleFonts.nunito(fontSize: 9.5, fontWeight: FontWeight.bold, color: color)),
          Text(status, style: GoogleFonts.robotoMono(fontSize: 10.5, fontWeight: FontWeight.w600, color: Colors.white)),
        ],
      ),
    );
  }

  Widget _buildAlarmsList(PowerAnalyzerProvider provider, List<AlarmEvent> alarms) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "ANOMALY & EVENT LOG (${alarms.length})",
              style: GoogleFonts.nunito(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.8,
                color: AppTheme.textMuted,
              ),
            ),
            if (alarms.isNotEmpty)
              InkWell(
                onTap: provider.clearAlarms,
                child: Text(
                  "CLEAR",
                  style: GoogleFonts.robotoMono(
                    fontSize: 9.5,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDim,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        if (alarms.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppTheme.surfaceLight.withAlpha(100),
              borderRadius: BorderRadius.circular(8),
              boxShadow: AppTheme.neuRaisedSm,
            ),
            child: Text(
              "No active power anomalies detected. System normal.",
              style: GoogleFonts.robotoMono(fontSize: 10.5, color: AppTheme.textDim),
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: math.min(alarms.length, 4),
            separatorBuilder: (context, index) => const SizedBox(height: 4),
            itemBuilder: (context, idx) {
              final alarm = alarms[idx];
              final color = alarm.severity == PowerHealthStatus.critical ? AppTheme.statusRed : AppTheme.statusYellow;
              final timeStr = DateFormat('HH:mm:ss').format(alarm.timestamp);

              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: color.withAlpha(15),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: color.withAlpha(60), width: 0.8),
                ),
                child: Row(
                  children: [
                    Icon(
                      alarm.severity == PowerHealthStatus.critical ? Icons.error_outline : Icons.warning_amber,
                      size: 14,
                      color: color,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            alarm.title,
                            style: GoogleFonts.robotoMono(fontSize: 10.5, fontWeight: FontWeight.bold, color: color),
                          ),
                          Text(
                            alarm.description,
                            style: GoogleFonts.robotoMono(fontSize: 9.5, color: AppTheme.textMuted),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      timeStr,
                      style: GoogleFonts.robotoMono(fontSize: 9.5, color: AppTheme.textDim),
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
