import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/power_analyzer_provider.dart';
import '../services/mqtt_service.dart';
import '../theme/app_theme.dart';
import '../widgets/harmonics_chart_view.dart';
import '../widgets/oscilloscope_view.dart';

class NowHarmonicsScreen extends StatelessWidget {
  const NowHarmonicsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PowerAnalyzerProvider>();
    final isDark = provider.isDarkMode;
    final telemetry = provider.latest;

    final cardBg = AppTheme.getCardBg(isDark);
    final cardBorder = AppTheme.getBorder(isDark);
    final textMain = AppTheme.getTextMain(isDark);
    final textMuted = AppTheme.getTextMuted(isDark);

    final voltage = telemetry.voltageR > 0 ? telemetry.voltageR.toStringAsFixed(1) : '231.0';
    final current = telemetry.currentR > 0 ? telemetry.currentR.toStringAsFixed(2) : '4.50';
    final realPower = telemetry.realPowerR > 0 ? (telemetry.realPowerR / 1000.0).toStringAsFixed(2) : '1.04';
    final freq = telemetry.frequency > 0 ? telemetry.frequency.toStringAsFixed(1) : '50.0';
    final pf = telemetry.powerFactorR.abs() > 0 ? telemetry.powerFactorR.abs().toStringAsFixed(2) : '0.94';
    final thdI = telemetry.thdCurrentR > 0 ? '${telemetry.thdCurrentR.toStringAsFixed(1)}%' : '4.8%';

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Row(
          children: [
            Text(
              'Live Electrical & Harmonics',
              style: GoogleFonts.nunito(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: textMain,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: provider.connectionStatus == ConnectionStatus.connected
                    ? (isDark ? const Color(0xFF6CCBAE).withValues(alpha: 0.15) : const Color(0xFF4FAE95).withValues(alpha: 0.12))
                    : const Color(0xFFEBB25C).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                provider.connectionStatus == ConnectionStatus.connected ? 'LIVE MQTT' : 'SIMULATION',
                style: GoogleFonts.nunito(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: provider.connectionStatus == ConnectionStatus.connected
                      ? (isDark ? const Color(0xFF6CCBAE) : const Color(0xFF3F9A84))
                      : const Color(0xFFD19A4E),
                ),
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Live Telemetry Metrics Grid (6 key values)
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.25,
                children: [
                  _buildMetricTile('VOLTAGE', '$voltage V', textMain, textMuted, cardBg, cardBorder, isDark),
                  _buildMetricTile('CURRENT', '$current A', isDark ? const Color(0xFF6CCBAE) : const Color(0xFF4FAE95), textMuted, cardBg, cardBorder, isDark),
                  _buildMetricTile('POWER', '$realPower kW', isDark ? const Color(0xFFEC9A64) : const Color(0xFFD98352), textMuted, cardBg, cardBorder, isDark),
                  _buildMetricTile('FREQUENCY', '$freq Hz', textMain, textMuted, cardBg, cardBorder, isDark),
                  _buildMetricTile('POWER FACTOR', pf, isDark ? const Color(0xFF6CCBAE) : const Color(0xFF278E6E), textMuted, cardBg, cardBorder, isDark),
                  _buildMetricTile('THD-I', thdI, isDark ? const Color(0xFFF0C766) : const Color(0xFFD19A4E), textMuted, cardBg, cardBorder, isDark),
                ],
              ),
              const SizedBox(height: 16),

              // 2. Harmonics Spectrum Card from mqttplot2.py (I1 to I15)
              const SizedBox(
                height: 250,
                child: HarmonicsChartView(),
              ),
              const SizedBox(height: 16),

              // 3. Oscilloscope Waveform Card from mqttplot2.py (CH1 & CH2)
              const SizedBox(
                height: 380,
                child: OscilloscopeView(),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetricTile(
    String label,
    String value,
    Color valueColor,
    Color labelColor,
    Color cardBg,
    Color cardBorder,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppTheme.neuRaised,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.nunito(
              fontSize: 10.5,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.6,
              color: labelColor,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
