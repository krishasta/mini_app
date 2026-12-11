import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/device_load_breakdown.dart';
import '../../providers/power_analyzer_provider.dart';
import '../../theme/app_theme.dart';
import 'sense_ui.dart';

/// Detail for one device: live power, recent trend, cost, history,
/// rename and on/off notifications.
class DeviceDetailScreen extends StatelessWidget {
  final String deviceId;

  const DeviceDetailScreen({super.key, required this.deviceId});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PowerAnalyzerProvider>();
    final isDark = provider.isDarkMode;
    TrackedAppliance? device;
    for (final a in provider.appliances) {
      if (a.id == deviceId) device = a;
    }

    if (device == null) {
      return Scaffold(
        backgroundColor: SenseColors.bg(isDark),
        appBar: AppBar(backgroundColor: SenseColors.bg(isDark), elevation: 0),
        body: Center(
          child: Text('This device is no longer tracked.',
              style: senseText(15, color: SenseColors.muted(isDark))),
        ),
      );
    }

    final a = device;
    final name = provider.applianceName(a);
    final watts = a.baseKw * 1000;
    final rate = provider.costPerKwh;
    final sym = provider.currencySymbol;
    final perHour = a.baseKw * rate;
    final perMonth8h = a.baseKw * 8 * 30 * rate;
    final history = provider.deviceEvents.where((e) => e.deviceId == a.id).take(20).toList();

    return Scaffold(
      backgroundColor: SenseColors.bg(isDark),
      appBar: AppBar(
        backgroundColor: SenseColors.bg(isDark),
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: SenseColors.text(isDark),
        actions: [
          IconButton(
            tooltip: 'Rename',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _rename(context, provider, a, name, isDark),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 40),
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
            child: Row(
              children: [
                DeviceIconBadge(icon: deviceIcon(a.iconName), color: a.themeColor, active: a.isOn, size: 64),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: senseText(24, weight: FontWeight.w800, color: SenseColors.text(isDark))),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: a.isOn ? AppTheme.brandGreen : SenseColors.other,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              a.isOn ? 'On · ${a.runtimeStatus}' : 'Off',
                              overflow: TextOverflow.ellipsis,
                              style: senseText(13, color: SenseColors.muted(isDark)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          if (a.anomalyNote.isNotEmpty)
            SenseCard(
              isDark: isDark,
              margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, color: AppTheme.brandOrange),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(a.anomalyNote,
                        style: senseText(14, weight: FontWeight.w700, color: AppTheme.brandOrange)),
                  ),
                ],
              ),
            ),

          // Power now + trend
          SenseCard(
            isDark: isDark,
            margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Using now', style: senseText(13, color: SenseColors.muted(isDark))),
                Text(
                  a.isOn ? formatWatts(watts) : '0 W',
                  style: senseText(40, weight: FontWeight.w300, color: SenseColors.text(isDark), spacing: -1),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: AppTheme.neuInsetDecoration(isDark: isDark, borderRadius: 18),
                  child: PowerAreaChart(
                    values: a.sparkline.map((v) => v * 1000).toList(),
                    color: a.themeColor,
                    height: 120,
                  ),
                ),
                const SizedBox(height: 6),
                Text('Recent readings', style: senseText(12, color: SenseColors.dim(isDark))),
              ],
            ),
          ),

          // Cost
          SenseSectionLabel('What it costs', isDark: isDark),
          SenseCard(
            isDark: isDark,
            child: Row(
              children: [
                Expanded(child: _stat('Per hour when on', '$sym${perHour.toStringAsFixed(2)}', isDark)),
                Container(width: 1, height: 40, color: AppTheme.getBorder(isDark)),
                const SizedBox(width: 16),
                Expanded(child: _stat('Monthly at 8 h/day', '$sym${perMonth8h.toStringAsFixed(0)}', isDark)),
              ],
            ),
          ),

          // Notifications
          SenseSectionLabel('Notifications', isDark: isDark),
          SenseCard(
            isDark: isDark,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Notify me when it turns on or off',
                          style: senseText(15, weight: FontWeight.w700, color: SenseColors.text(isDark))),
                      Text('Shows up in your alerts',
                          style: senseText(12, color: SenseColors.muted(isDark))),
                    ],
                  ),
                ),
                Switch(
                  value: provider.isDeviceNotifyOn(a.id),
                  activeThumbColor: AppTheme.brandTeal,
                  onChanged: (v) => provider.setDeviceNotify(a.id, v),
                ),
              ],
            ),
          ),

          // History
          SenseSectionLabel('History', isDark: isDark),
          if (history.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text('No on/off events recorded yet.',
                  style: senseText(14, color: SenseColors.muted(isDark))),
            )
          else
            SenseCard(
              isDark: isDark,
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  for (int i = 0; i < history.length; i++) ...[
                    if (i > 0) Divider(height: 1, indent: 18, endIndent: 18, color: AppTheme.getBorder(isDark)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                      child: Row(
                        children: [
                          Icon(
                            history[i].turnedOn ? Icons.power_rounded : Icons.power_off_rounded,
                            size: 18,
                            color: history[i].turnedOn ? AppTheme.brandTeal : SenseColors.dim(isDark),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              history[i].turnedOn
                                  ? 'Turned on · ${formatWatts(history[i].watts)}'
                                  : 'Turned off',
                              style: senseText(14, color: SenseColors.text(isDark)),
                            ),
                          ),
                          Text(timeAgo(history[i].time), style: senseText(12, color: SenseColors.dim(isDark))),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),

          // Remove
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
            child: TextButton.icon(
              onPressed: () => _confirmRemove(context, provider, a, name, isDark),
              icon: const Icon(Icons.delete_outline_rounded, color: AppTheme.brandRed),
              label: Text('Remove device', style: senseText(14, weight: FontWeight.w700, color: AppTheme.brandRed)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: senseText(12, color: SenseColors.muted(isDark))),
        const SizedBox(height: 4),
        Text(value, style: senseText(24, weight: FontWeight.w700, color: SenseColors.text(isDark))),
      ],
    );
  }

  Future<void> _rename(BuildContext context, PowerAnalyzerProvider provider, TrackedAppliance a,
      String current, bool isDark) async {
    final controller = TextEditingController(text: current);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: SenseColors.bg(isDark),
        title: Text('Rename device', style: senseText(18, weight: FontWeight.w800, color: SenseColors.text(isDark))),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: senseText(15, color: SenseColors.text(isDark)),
          decoration: const InputDecoration(hintText: 'Bedroom AC'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, controller.text), child: const Text('Save')),
        ],
      ),
    );
    if (result != null) provider.renameAppliance(a.id, result);
  }

  Future<void> _confirmRemove(BuildContext context, PowerAnalyzerProvider provider, TrackedAppliance a,
      String name, bool isDark) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: SenseColors.bg(isDark),
        title: Text('Remove $name?', style: senseText(18, weight: FontWeight.w800, color: SenseColors.text(isDark))),
        content: Text('It will stop showing in your devices and timeline.',
            style: senseText(14, color: SenseColors.muted(isDark))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Remove', style: senseText(14, weight: FontWeight.w700, color: AppTheme.brandRed)),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      provider.removeAppliance(a.id);
      Navigator.of(context).pop();
    }
  }
}
