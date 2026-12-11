import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/power_analyzer_provider.dart';
import '../../theme/app_theme.dart';
import '../tips_maintenance_screen.dart';
import '../weekly_report_screen.dart';
import '../world_vs_me_screen.dart';
import 'sense_ui.dart';

/// "Dashboard": usage and bill estimate, monthly goal, Always On,
/// Watt Check, and links to reports and comparisons.
class SenseDashboardScreen extends StatelessWidget {
  const SenseDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<PowerAnalyzerProvider>();
    final isDark = p.isDarkMode;
    final sym = p.currencySymbol;
    final used = p.accumulatedEnergyKWh;
    final projected = p.projectedMonthKwh;
    final goal = p.monthlyGoalKwh;
    final goalFrac = goal <= 0 ? 0.0 : (projected / goal).clamp(0.0, 1.0);
    final overGoal = projected > goal;
    final aoWatts = p.alwaysOnWatts;
    final aoMonthCost = aoWatts * 24 * 30 / 1000 * p.costPerKwh;
    final aoShare = p.averageWatts <= 0 ? 0.0 : (aoWatts / p.averageWatts * 100).clamp(0.0, 100.0);

    return Scaffold(
      backgroundColor: SenseColors.bg(isDark),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 120),
          children: [
            SenseTitle(title: 'Dashboard', isDark: isDark),

            // Usage
            SenseCard(
              isDark: isDark,
              margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _cardHeader('Usage', Icons.bar_chart_rounded, isDark),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Energy used', style: senseText(12, color: SenseColors.muted(isDark))),
                            Text('${used.toStringAsFixed(1)} kWh',
                                style: senseText(32, weight: FontWeight.w300, color: SenseColors.text(isDark))),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('Cost so far', style: senseText(12, color: SenseColors.muted(isDark))),
                          Text('$sym${(used * p.costPerKwh).toStringAsFixed(0)}',
                              style: senseText(24, weight: FontWeight.w700, color: AppTheme.brandYellow)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: AppTheme.neuInsetDecoration(isDark: isDark, borderRadius: 18),
                    child: Row(
                      children: [
                        const Icon(Icons.trending_up_rounded, color: AppTheme.brandTeal),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'At today\'s rate you\'re on track for ${projected.toStringAsFixed(0)} kWh '
                            '(about $sym${p.projectedMonthCost.toStringAsFixed(0)}) this month.',
                            style: senseText(13, color: SenseColors.text(isDark), height: 1.4),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('Tariff: $sym${p.costPerKwh.toStringAsFixed(2)} per kWh',
                      style: senseText(11, color: SenseColors.dim(isDark))),
                ],
              ),
            ),

            // Goal
            SenseCard(
              isDark: isDark,
              onTap: () => _editGoal(context, p, isDark),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _cardHeader('Monthly goal', Icons.flag_outlined, isDark,
                      trailing: Text('Edit', style: senseText(12, weight: FontWeight.w800, color: AppTheme.brandTeal))),
                  const SizedBox(height: 14),
                  Text(
                    overGoal
                        ? '${(projected - goal).toStringAsFixed(0)} kWh over your ${goal.toStringAsFixed(0)} kWh goal'
                        : '${(goal - projected).toStringAsFixed(0)} kWh under your ${goal.toStringAsFixed(0)} kWh goal',
                    style: senseText(16, weight: FontWeight.w700,
                        color: overGoal ? AppTheme.brandOrange : AppTheme.brandGreen),
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: goalFrac,
                      minHeight: 10,
                      color: overGoal ? AppTheme.brandOrange : AppTheme.brandTeal,
                      backgroundColor: AppTheme.getCardInnerBg(isDark),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text('Projected ${projected.toStringAsFixed(0)} of ${goal.toStringAsFixed(0)} kWh',
                      style: senseText(12, color: SenseColors.dim(isDark))),
                ],
              ),
            ),

            // Always On
            SenseCard(
              isDark: isDark,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _cardHeader('Always On', Icons.power_rounded, isDark),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(formatWatts(aoWatts),
                                style: senseText(32, weight: FontWeight.w300, color: SenseColors.text(isDark))),
                            Text('${aoShare.toStringAsFixed(0)}% of your average use',
                                style: senseText(12, color: SenseColors.muted(isDark))),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('Per month', style: senseText(12, color: SenseColors.muted(isDark))),
                          Text('$sym${aoMonthCost.toStringAsFixed(0)}',
                              style: senseText(24, weight: FontWeight.w700, color: AppTheme.brandYellow)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Standby power from routers, set-top boxes and chargers. Switching them off at the plug cuts this.',
                    style: senseText(13, color: SenseColors.muted(isDark), height: 1.4),
                  ),
                ],
              ),
            ),

            // Watt Check
            WattCheckCard(isDark: isDark),

            // Explore
            SenseSectionLabel('Explore', isDark: isDark),
            _link(context, 'Weekly report', 'How this week compares with last week',
                Icons.insights_rounded, const WeeklyReportScreen(), isDark),
            _link(context, 'Compare with similar homes', 'See how your use stacks up nearby',
                Icons.people_outline_rounded, const WorldVsMeScreen(), isDark),
            _link(context, 'Tips and maintenance', 'Save energy and keep appliances healthy',
                Icons.lightbulb_outline_rounded, const TipsMaintenanceScreen(), isDark),
          ],
        ),
      ),
    );
  }

  Widget _cardHeader(String title, IconData icon, bool isDark, {Widget? trailing}) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppTheme.brandTeal),
        const SizedBox(width: 8),
        Expanded(
          child: Text(title, style: senseText(16, weight: FontWeight.w800, color: SenseColors.text(isDark))),
        ),
        if (trailing != null) trailing,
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

  Future<void> _editGoal(BuildContext context, PowerAnalyzerProvider p, bool isDark) async {
    double value = p.monthlyGoalKwh;
    await showModalBottomSheet(
      context: context,
      backgroundColor: SenseColors.bg(isDark),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 36),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Monthly goal', style: senseText(20, weight: FontWeight.w800, color: SenseColors.text(isDark))),
              const SizedBox(height: 6),
              Text('${value.round()} kWh · about ${p.currencySymbol}${(value * p.costPerKwh).round()}',
                  style: senseText(16, color: SenseColors.muted(isDark))),
              Slider(
                value: value,
                min: 50,
                max: 1000,
                divisions: 95,
                activeColor: AppTheme.brandTeal,
                onChanged: (v) => setLocal(() => value = v),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () {
                    p.setMonthlyGoal(value);
                    Navigator.pop(ctx);
                  },
                  child: Text('Save goal', style: senseText(14, weight: FontWeight.w800, color: AppTheme.brandTeal)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _WattStep { idle, baseline, measuring, result }

/// Measures one appliance: averages power with it off, then with it on,
/// and reports the difference.
class WattCheckCard extends StatefulWidget {
  final bool isDark;
  const WattCheckCard({super.key, required this.isDark});

  @override
  State<WattCheckCard> createState() => _WattCheckCardState();
}

class _WattCheckCardState extends State<WattCheckCard> {
  _WattStep _step = _WattStep.idle;
  Timer? _timer;
  final List<double> _samples = [];
  double _baseline = 0;
  double _result = 0;
  int _secondsLeft = 0;

  static const _baselineSeconds = 5;
  static const _measureSeconds = 10;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    _samples.clear();
    setState(() {
      _step = _WattStep.baseline;
      _secondsLeft = _baselineSeconds;
    });
    _runPhase(_baselineSeconds, () {
      _baseline = _avg();
      _samples.clear();
      setState(() {
        _step = _WattStep.measuring;
        _secondsLeft = _measureSeconds;
      });
      _runPhase(_measureSeconds, () {
        // ignore the first readings while the device ramps up
        final settled = _samples.length > 6 ? _samples.sublist(4) : _samples;
        final onAvg = settled.isEmpty ? _baseline : settled.reduce((a, b) => a + b) / settled.length;
        setState(() {
          _result = (onAvg - _baseline).clamp(0.0, double.infinity);
          _step = _WattStep.result;
        });
      });
    });
  }

  void _runPhase(int seconds, VoidCallback done) {
    _timer?.cancel();
    int ticks = 0;
    _timer = Timer.periodic(const Duration(milliseconds: 500), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      _samples.add(context.read<PowerAnalyzerProvider>().liveWatts);
      ticks++;
      if (ticks % 2 == 0) setState(() => _secondsLeft = seconds - ticks ~/ 2);
      if (ticks >= seconds * 2) {
        t.cancel();
        done();
      }
    });
  }

  double _avg() => _samples.isEmpty ? 0 : _samples.reduce((a, b) => a + b) / _samples.length;

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final p = context.watch<PowerAnalyzerProvider>();
    final sym = p.currencySymbol;

    Widget body = const SizedBox.shrink();
    switch (_step) {
      case _WattStep.idle:
        body = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Find out how much power any device uses. Works best with things that switch on instantly, '
              'like lights, fans, kettles or hair dryers.',
              style: senseText(13, color: SenseColors.muted(isDark), height: 1.4),
            ),
            const SizedBox(height: 14),
            _button('Start Watt Check', _start),
          ],
        );
        break;
      case _WattStep.baseline:
        body = _progress('Keep the device OFF', 'Measuring your home\'s background power… $_secondsLeft s',
            1 - _secondsLeft / _baselineSeconds, isDark);
        break;
      case _WattStep.measuring:
        body = _progress('Now switch it ON', 'Measuring… $_secondsLeft s',
            1 - _secondsLeft / _measureSeconds, isDark);
        break;
      case _WattStep.result:
        final perHour = _result / 1000 * p.costPerKwh;
        body = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Your device uses about', style: senseText(13, color: SenseColors.muted(isDark))),
            Text(formatWatts(_result),
                style: senseText(36, weight: FontWeight.w300, color: SenseColors.text(isDark))),
            Text('$sym${perHour.toStringAsFixed(2)} per hour · $sym${(perHour * 4 * 30).toStringAsFixed(0)} a month at 4 h/day',
                style: senseText(13, weight: FontWeight.w700, color: AppTheme.brandYellow)),
            if (_result < 5) ...[
              const SizedBox(height: 8),
              Text('That\'s very small, or the device didn\'t turn on. Try again.',
                  style: senseText(12, color: SenseColors.dim(isDark))),
            ],
            const SizedBox(height: 14),
            _button('Check another device', _start),
          ],
        );
    }

    return SenseCard(
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.electrical_services_rounded, size: 18, color: AppTheme.brandTeal),
              const SizedBox(width: 8),
              Text('Watt Check', style: senseText(16, weight: FontWeight.w800, color: SenseColors.text(isDark))),
            ],
          ),
          const SizedBox(height: 12),
          AnimatedSize(duration: const Duration(milliseconds: 250), child: body),
        ],
      ),
    );
  }

  Widget _progress(String title, String sub, double frac, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: senseText(20, weight: FontWeight.w800, color: AppTheme.brandTeal)),
        const SizedBox(height: 4),
        Text(sub, style: senseText(13, color: SenseColors.muted(isDark))),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: frac.clamp(0.0, 1.0),
            minHeight: 8,
            color: AppTheme.brandTeal,
            backgroundColor: AppTheme.getCardInnerBg(isDark),
          ),
        ),
      ],
    );
  }

  Widget _button(String label, VoidCallback onTap) {
    return NeuPressable(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppTheme.brandTeal,
          borderRadius: BorderRadius.circular(18),
          boxShadow: AppTheme.neuRaisedSm,
        ),
        child: Text(label, style: senseText(15, weight: FontWeight.w800, color: const Color(0xFF0F1220))),
      ),
    );
  }
}
