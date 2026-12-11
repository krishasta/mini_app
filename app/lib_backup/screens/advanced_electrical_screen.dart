import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/power_analyzer_provider.dart';

class AdvancedElectricalScreen extends StatelessWidget {
  const AdvancedElectricalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PowerAnalyzerProvider>();
    final isDark = provider.isDarkMode;
    final telemetry = provider.latest;

    final bgColor = isDark ? const Color(0xFF0B111E) : const Color(0xFFF8FAFC);
    final cardBg = isDark ? const Color(0xFF131D30) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF1E2D48) : const Color(0xFFE2E8F0);
    final textMain = isDark ? Colors.white : const Color(0xFF0F172A);
    final textMuted = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    // Live Snapshot values from MQTT or defaults
    final voltage = telemetry.voltageR > 0 ? telemetry.voltageR.toStringAsFixed(0) : '231';
    final freq = telemetry.frequency > 0 ? telemetry.frequency.toStringAsFixed(1) : '50.1';
    final pf = telemetry.powerFactorR.abs() > 0 ? telemetry.powerFactorR.abs().toStringAsFixed(2) : '0.94';
    final thdV = telemetry.thdVoltageR > 0 ? '${telemetry.thdVoltageR.toStringAsFixed(1)}%' : '3.2%';

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: textMain, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Advanced electrical settings',
          style: GoogleFonts.inter(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: textMain,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          children: [
            // Notice Banner (Page 17)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF161F2E) : const Color(0xFFFEF3C7).withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFFFACC15).withValues(alpha: 0.4),
                  width: 1,
                ),
              ),
              child: Text(
                'Optional and technical — most people never need to touch this page. Everything here is a monitoring alert, not automatic protection: we can notify you, we can\'t cut power or trip a breaker.',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  height: 1.45,
                  color: isDark ? const Color(0xFFFACC15) : const Color(0xFFB45309),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // LIVE SNAPSHOT
            Text(
              'LIVE SNAPSHOT',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
                color: textMuted,
              ),
            ),
            const SizedBox(height: 10),

            // 6-Card Metric Grid
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 3,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.15,
              children: [
                _buildSnapshotTile('VOLTAGE', '$voltage V', textMain, textMuted, cardBg, cardBorder),
                _buildSnapshotTile('FREQUENCY', '$freq Hz', textMain, textMuted, cardBg, cardBorder),
                _buildSnapshotTile('POWER FACTOR', pf, const Color(0xFF38E1B0), textMuted, cardBg, cardBorder),
                _buildSnapshotTile('VOLTAGE THD', thdV, textMain, textMuted, cardBg, cardBorder),
                _buildSnapshotTile('PHASE BALANCE', 'OK', const Color(0xFF38E1B0), textMuted, cardBg, cardBorder),
                _buildSnapshotTile('SURGES TODAY', '0', textMain, textMuted, cardBg, cardBorder),
              ],
            ),
            const SizedBox(height: 24),

            // VOLTAGE & FREQUENCY ALERTS
            Text(
              'VOLTAGE & FREQUENCY ALERTS',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
                color: textMuted,
              ),
            ),
            const SizedBox(height: 12),

            _buildAlertRow('Over-voltage alert', 'Notify above this — can\'t cut power', '${provider.overVoltageAlert.toInt()} V', const Color(0xFFEF4444), textMain, textMuted),
            const Divider(height: 20),
            _buildAlertRow('Low-voltage alert', 'Notify below this — can\'t cut power', '${provider.lowVoltageAlert.toInt()} V', const Color(0xFFEF4444), textMain, textMuted),
            const Divider(height: 20),
            _buildAlertRow('Frequency band', 'Flag fluctuations outside this', '${provider.freqLowBand}–${provider.freqHighBand} Hz', const Color(0xFFFACC15), textMain, textMuted),
            const Divider(height: 20),
            _buildAlertRow('Over-current alert', 'Notify above this — monitoring only', '${provider.overCurrentAlert.toInt()} A', const Color(0xFFEF4444), textMain, textMuted),
            const SizedBox(height: 24),

            // POWER QUALITY
            Text(
              'POWER QUALITY',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
                color: textMuted,
              ),
            ),
            const SizedBox(height: 12),

            _buildAlertRow('Power factor alert', 'Flag when PF drops below this — worth knowing before EB penalizes it', '< ${provider.pfAlertThreshold.toStringAsFixed(2)}', const Color(0xFFFACC15), textMain, textMuted),
            const Divider(height: 20),
            _buildAlertRow('Voltage THD alert', 'Harmonic distortion — high values stress motors & electronics', '> ${provider.vThdAlertThreshold.toInt()}%', const Color(0xFFFACC15), textMain, textMuted),
            const Divider(height: 20),
            _buildAlertRow('Current THD alert', 'Distorted current draw — common with dimmers, inverters, chargers', '> ${provider.iThdAlertThreshold.toInt()}%', const Color(0xFFFACC15), textMain, textMuted),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSnapshotTile(String label, String value, Color valueColor, Color labelColor, Color cardBg, Color cardBorder) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cardBorder),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 9,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.6,
              color: labelColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlertRow(String title, String subtitle, String value, Color valueColor, Color textMain, Color textMuted) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: textMain,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  color: textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
