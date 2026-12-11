import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/device_load_breakdown.dart';
import '../../providers/power_analyzer_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/add_device_dialog.dart';
import '../sensor_training_screen.dart';
import 'device_detail_screen.dart';
import 'sense_ui.dart';

/// "Devices": every known device, running ones first.
class DevicesScreen extends StatelessWidget {
  const DevicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PowerAnalyzerProvider>();
    final isDark = provider.isDarkMode;
    final all = provider.appliances;
    final on = all.where((a) => a.isOn).toList()
      ..sort((a, b) => b.baseKw.compareTo(a.baseKw));
    final off = all.where((a) => !a.isOn).toList()
      ..sort((a, b) => provider.applianceName(a).compareTo(provider.applianceName(b)));

    return Scaffold(
      backgroundColor: SenseColors.bg(isDark),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 120),
          children: [
            SenseTitle(
              title: 'Devices',
              isDark: isDark,
              actions: [
                SenseIconButton(
                  icon: Icons.add_rounded,
                  isDark: isDark,
                  onTap: () => showDialog(context: context, builder: (_) => const AddDeviceDialog()),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: Text(
                '${all.length} devices · ${on.length} running now',
                style: senseText(14, color: SenseColors.muted(isDark)),
              ),
            ),

            // Always On summary row
            SenseCard(
              isDark: isDark,
              margin: const EdgeInsets.fromLTRB(16, 14, 16, 4),
              child: Row(
                children: [
                  const DeviceIconBadge(icon: Icons.power_rounded, color: SenseColors.alwaysOn),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Always On', style: senseText(16, weight: FontWeight.w700, color: SenseColors.text(isDark))),
                        Text('Standby power that never switches off',
                            style: senseText(12, color: SenseColors.muted(isDark))),
                      ],
                    ),
                  ),
                  Text(formatWatts(provider.alwaysOnWatts),
                      style: senseText(16, weight: FontWeight.w800, color: SenseColors.text(isDark))),
                ],
              ),
            ),

            SenseSectionLabel('On now', isDark: isDark, trailing: _count(on.length, isDark)),
            if (on.isEmpty)
              _empty('Nothing detected running right now.', isDark)
            else
              _group(context, on, provider, isDark),

            SenseSectionLabel('Off', isDark: isDark, trailing: _count(off.length, isDark)),
            if (off.isEmpty)
              _empty('All your devices are running.', isDark)
            else
              _group(context, off, provider, isDark),

            // Help detect more devices
            SenseCard(
              isDark: isDark,
              margin: const EdgeInsets.fromLTRB(16, 20, 16, 8),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SensorTrainingScreen()),
              ),
              child: Row(
                children: [
                  const DeviceIconBadge(icon: Icons.auto_awesome_rounded, color: AppTheme.brandTeal),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Help find more devices',
                            style: senseText(16, weight: FontWeight.w700, color: SenseColors.text(isDark))),
                        Text('Answer a few questions to train detection',
                            style: senseText(12, color: SenseColors.muted(isDark))),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: SenseColors.dim(isDark)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _count(int n, bool isDark) => Text('$n', style: senseText(12, weight: FontWeight.w800, color: SenseColors.dim(isDark)));

  Widget _empty(String text, bool isDark) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
        child: Text(text, style: senseText(14, color: SenseColors.muted(isDark))),
      );

  Widget _group(BuildContext context, List<TrackedAppliance> list, PowerAnalyzerProvider provider, bool isDark) {
    return SenseCard(
      isDark: isDark,
      padding: const EdgeInsets.symmetric(vertical: 6),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      child: Column(
        children: [
          for (int i = 0; i < list.length; i++) ...[
            if (i > 0) Divider(height: 1, indent: 72, color: AppTheme.getBorder(isDark)),
            _DeviceRow(appliance: list[i], provider: provider, isDark: isDark),
          ],
        ],
      ),
    );
  }
}

class _DeviceRow extends StatelessWidget {
  final TrackedAppliance appliance;
  final PowerAnalyzerProvider provider;
  final bool isDark;

  const _DeviceRow({required this.appliance, required this.provider, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final a = appliance;
    return NeuPressable(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => DeviceDetailScreen(deviceId: a.id)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            DeviceIconBadge(icon: deviceIcon(a.iconName), color: a.themeColor, active: a.isOn),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(provider.applianceName(a),
                      overflow: TextOverflow.ellipsis,
                      style: senseText(15, weight: FontWeight.w700, color: SenseColors.text(isDark))),
                  const SizedBox(height: 2),
                  Text(
                    a.anomalyNote.isNotEmpty ? a.anomalyNote : a.runtimeStatus,
                    overflow: TextOverflow.ellipsis,
                    style: senseText(12,
                        color: a.anomalyNote.isNotEmpty ? AppTheme.brandOrange : SenseColors.muted(isDark)),
                  ),
                ],
              ),
            ),
            Text(
              a.isOn ? formatWatts(a.baseKw * 1000) : 'Off',
              style: senseText(15,
                  weight: FontWeight.w800,
                  color: a.isOn ? SenseColors.text(isDark) : SenseColors.dim(isDark)),
            ),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right_rounded, color: SenseColors.dim(isDark), size: 20),
          ],
        ),
      ),
    );
  }
}
