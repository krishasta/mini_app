import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/power_analyzer_provider.dart';
import '../../theme/app_theme.dart';
import '../advanced_electrical_screen.dart';
import '../live_meter_screen.dart';
import '../now_harmonics_screen.dart';
import 'sense_ui.dart';

/// "Meter": a live power graph you can zoom out on, plus power quality
/// readings (the electrical detail Sense keeps hidden).
class MeterScreen extends StatefulWidget {
  const MeterScreen({super.key});

  @override
  State<MeterScreen> createState() => _MeterScreenState();
}

class _MeterScreenState extends State<MeterScreen> {
  static const _ranges = <String, Duration>{
    '1 min': Duration(minutes: 1),
    '15 min': Duration(minutes: 15),
    '1 hour': Duration(hours: 1),
    '6 hours': Duration(hours: 6),
  };
  String _range = '15 min';

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PowerAnalyzerProvider>();
    final isDark = provider.isDarkMode;
    final t = provider.latest;
    final cutoff = DateTime.now().subtract(_ranges[_range]!);
    final samples = provider.powerLog.where((s) => s.time.isAfter(cutoff)).toList();
    final values = samples.map((s) => s.watts).toList();
    final peak = values.isEmpty ? 0.0 : values.reduce(math.max);
    final low = values.isEmpty ? 0.0 : values.reduce(math.min);
    final avg = values.isEmpty ? 0.0 : values.reduce((a, b) => a + b) / values.length;
    final spanHours = samples.length < 2
        ? 0.0
        : samples.last.time.difference(samples.first.time).inSeconds / 3600.0;
    final energyKwh = avg * spanHours / 1000.0;

    return Scaffold(
      backgroundColor: SenseColors.bg(isDark),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 120),
          children: [
            SenseTitle(title: 'Meter', isDark: isDark),

            // Graph card
            SenseCard(
              isDark: isDark,
              margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(formatWatts(provider.liveWatts),
                          style: senseText(36, weight: FontWeight.w300, color: SenseColors.text(isDark), spacing: -1)),
                      const Spacer(),
                      LiveDot(connected: provider.isConnected),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.fromLTRB(10, 14, 10, 10),
                    decoration: AppTheme.neuInsetDecoration(isDark: isDark, borderRadius: 20),
                    child: values.length < 2
                        ? SizedBox(
                            height: 200,
                            child: Center(
                              child: Text('Collecting readings…',
                                  style: senseText(14, color: SenseColors.muted(isDark))),
                            ),
                          )
                        : PowerAreaChart(values: downsample(values, 180), height: 200),
                  ),
                  const SizedBox(height: 14),
                  // Range selector
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: AppTheme.neuInsetDecoration(isDark: isDark, borderRadius: 18),
                    child: Row(
                      children: [
                        for (final r in _ranges.keys)
                          Expanded(
                            child: NeuPressable(
                              onTap: () => setState(() => _range = r),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(vertical: 9),
                                decoration: r == _range
                                    ? AppTheme.neuDecoration(isDark: isDark, borderRadius: 14, small: true)
                                    : const BoxDecoration(),
                                alignment: Alignment.center,
                                child: Text(
                                  r,
                                  style: senseText(12,
                                      weight: FontWeight.w800,
                                      color: r == _range ? AppTheme.brandTeal : SenseColors.muted(isDark)),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _mini('Peak', formatWatts(peak), isDark),
                      _mini('Average', formatWatts(avg), isDark),
                      _mini('Lowest', formatWatts(low), isDark),
                      _mini('Energy', '${energyKwh.toStringAsFixed(2)} kWh', isDark),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'History builds up while the app is running.',
                style: senseText(12, color: SenseColors.dim(isDark)),
              ),
            ),

            // Power quality
            SenseSectionLabel('Power quality', isDark: isDark),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 1.7,
                children: [
                  _quality('Voltage', '${t.voltageR.toStringAsFixed(1)} V',
                      _voltColor(t.voltageR, provider), Icons.bolt_rounded, isDark),
                  _quality('Current', '${t.currentR.toStringAsFixed(2)} A',
                      AppTheme.brandTeal, Icons.speed_rounded, isDark),
                  _quality('Power factor', t.powerFactorR.abs().toStringAsFixed(2),
                      AppTheme.pfColor(t.powerFactorR.abs()), Icons.tune_rounded, isDark),
                  _quality('Frequency', '${t.frequency.toStringAsFixed(1)} Hz',
                      AppTheme.brandTeal, Icons.waves_rounded, isDark),
                  _quality('Current THD', '${t.thdCurrentR.toStringAsFixed(1)} %',
                      AppTheme.thdColor(t.thdCurrentR), Icons.graphic_eq_rounded, isDark),
                  _quality('Voltage THD', '${t.thdVoltageR.toStringAsFixed(1)} %',
                      AppTheme.thdColor(t.thdVoltageR), Icons.show_chart_rounded, isDark),
                ],
              ),
            ),

            // Phases
            SenseSectionLabel('Phases', isDark: isDark),
            SenseCard(
              isDark: isDark,
              child: Column(
                children: [
                  _phase('R', t.realPowerR, t.voltageR, AppTheme.phaseR, isDark),
                  const SizedBox(height: 14),
                  _phase('Y', t.realPowerY, t.voltageY, AppTheme.phaseY, isDark),
                  const SizedBox(height: 14),
                  _phase('B', t.realPowerB, t.voltageB, AppTheme.phaseB, isDark),
                ],
              ),
            ),

            // Deeper tools
            SenseSectionLabel('Advanced', isDark: isDark),
            _link(context, 'Waveform and harmonics', 'Oscilloscope view of current and voltage',
                Icons.ssid_chart_rounded, const NowHarmonicsScreen(), isDark),
            _link(context, 'Live electrical meter', 'Power triangle, crest factor, phase angle',
                Icons.speed_rounded, const LiveMeterScreen(), isDark),
            _link(context, 'Alert thresholds', 'Set voltage, current and PF limits',
                Icons.tune_rounded, const AdvancedElectricalScreen(), isDark),
          ],
        ),
      ),
    );
  }

  Color _voltColor(double v, PowerAnalyzerProvider p) {
    if (v <= 0) return SenseColors.other;
    if (v > p.overVoltageAlert || v < p.lowVoltageAlert) return AppTheme.brandRed;
    if (v > 250 || v < 207) return AppTheme.brandYellow;
    return AppTheme.brandGreen;
  }

  Widget _mini(String label, String value, bool isDark) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: senseText(11, color: SenseColors.dim(isDark))),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: senseText(14, weight: FontWeight.w800, color: SenseColors.text(isDark))),
          ),
        ],
      ),
    );
  }

  Widget _quality(String label, String value, Color status, IconData icon, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.neuDecoration(isDark: isDark, borderRadius: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: status),
              const SizedBox(width: 6),
              Expanded(
                child: Text(label,
                    overflow: TextOverflow.ellipsis,
                    style: senseText(12, color: SenseColors.muted(isDark))),
              ),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: status, shape: BoxShape.circle),
              ),
            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: senseText(22, weight: FontWeight.w700, color: SenseColors.text(isDark))),
          ),
        ],
      ),
    );
  }

  Widget _phase(String name, double watts, double volts, Color color, bool isDark) {
    final frac = (watts / 3000).clamp(0.0, 1.0);
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: color.withValues(alpha: 0.18), shape: BoxShape.circle),
          child: Text(name, style: senseText(14, weight: FontWeight.w800, color: color)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(formatWatts(watts),
                      style: senseText(15, weight: FontWeight.w800, color: SenseColors.text(isDark))),
                  const Spacer(),
                  Text('${volts.toStringAsFixed(1)} V', style: senseText(12, color: SenseColors.muted(isDark))),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: frac,
                  minHeight: 6,
                  color: color,
                  backgroundColor: AppTheme.getCardInnerBg(isDark),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _link(BuildContext context, String title, String sub, IconData icon, Widget page, bool isDark) {
    return SenseCard(
      isDark: isDark,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.all(16),
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => page)),
      child: Row(
        children: [
          DeviceIconBadge(icon: icon, color: AppTheme.brandTeal, size: 40),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: senseText(15, weight: FontWeight.w700, color: SenseColors.text(isDark))),
                Text(sub, style: senseText(12, color: SenseColors.muted(isDark))),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: SenseColors.dim(isDark)),
        ],
      ),
    );
  }
}
