import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/device_load_breakdown.dart';
import '../../providers/power_analyzer_provider.dart';
import '../../theme/app_theme.dart';
import '../notifications_screen.dart';
import 'device_detail_screen.dart';
import 'sense_ui.dart';

/// "Now": live total power, a bubble per running device, and a timeline
/// of devices turning on and off.
class NowScreen extends StatelessWidget {
  const NowScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PowerAnalyzerProvider>();
    final isDark = provider.isDarkMode;
    final total = provider.liveWatts;
    final alwaysOn = provider.alwaysOnWatts;
    final onDevices = provider.appliances.where((a) => a.isOn && a.baseKw > 0).toList();
    final deviceWatts = onDevices.fold<double>(0, (s, a) => s + a.baseKw * 1000);
    final other = math.max(0.0, total - deviceWatts - alwaysOn);
    final events = provider.deviceEvents;

    final bubbles = <_BubbleData>[
      for (final a in onDevices)
        _BubbleData(
          id: a.id,
          label: provider.applianceName(a),
          watts: a.baseKw * 1000,
          color: a.themeColor,
          icon: deviceIcon(a.iconName),
          appliance: a,
        ),
      if (alwaysOn > 0)
        _BubbleData(
          id: '_always_on',
          label: 'Always On',
          watts: alwaysOn,
          color: SenseColors.alwaysOn,
          icon: Icons.power_rounded,
        ),
      if (other > 1)
        _BubbleData(
          id: '_other',
          label: 'Other',
          watts: other,
          color: SenseColors.other,
          icon: Icons.help_outline_rounded,
        ),
    ];

    return Scaffold(
      backgroundColor: SenseColors.bg(isDark),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 120),
          children: [
            SenseTitle(
              title: 'Now',
              isDark: isDark,
              actions: [
                SenseIconButton(
                  icon: Icons.notifications_none_rounded,
                  isDark: isDark,
                  showDot: provider.notifications.isNotEmpty,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const NotificationsScreen()),
                  ),
                ),
              ],
            ),

            // Total power readout
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LiveDot(connected: provider.isConnected),
                  const SizedBox(height: 4),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: total, end: total),
                    duration: const Duration(milliseconds: 600),
                    builder: (context, v, _) => Text(
                      formatWatts(v),
                      style: senseText(52, weight: FontWeight.w300, color: SenseColors.text(isDark), spacing: -1.5),
                    ),
                  ),
                  Text(
                    'Your home is using right now',
                    style: senseText(14, color: SenseColors.muted(isDark)),
                  ),
                ],
              ),
            ),

            // Bubble field
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Container(
                height: 340,
                decoration: AppTheme.neuInsetDecoration(isDark: isDark, borderRadius: 28),
                child: bubbles.isEmpty
                    ? Center(
                        child: Text(
                          'Waiting for live data…',
                          style: senseText(14, color: SenseColors.muted(isDark)),
                        ),
                      )
                    : LayoutBuilder(
                        builder: (context, c) => _BubbleField(
                          bubbles: bubbles,
                          size: Size(c.maxWidth, c.maxHeight),
                          onTap: (b) => _openBubble(context, b, isDark, provider),
                        ),
                      ),
              ),
            ),

            // Legend chips
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _chip('Devices', formatWatts(deviceWatts), AppTheme.brandTeal, isDark),
                  _chip('Always On', formatWatts(alwaysOn), SenseColors.alwaysOn, isDark),
                  _chip('Other', formatWatts(other), SenseColors.other, isDark),
                ],
              ),
            ),

            // Timeline
            SenseSectionLabel('Timeline', isDark: isDark),
            if (events.isEmpty)
              SenseCard(
                isDark: isDark,
                child: Row(
                  children: [
                    const DeviceIconBadge(icon: Icons.timeline_rounded, color: AppTheme.brandTeal),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        'Devices will appear here as they turn on and off.',
                        style: senseText(14, color: SenseColors.muted(isDark), height: 1.4),
                      ),
                    ),
                  ],
                ),
              )
            else
              SenseCard(
                isDark: isDark,
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    for (int i = 0; i < math.min(events.length, 30); i++) ...[
                      if (i > 0)
                        Divider(height: 1, indent: 72, color: AppTheme.getBorder(isDark)),
                      _TimelineRow(event: events[i], isDark: isDark),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label, String value, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: AppTheme.neuDecoration(isDark: isDark, borderRadius: 18, small: true),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(label, style: senseText(12, color: SenseColors.muted(isDark))),
          const SizedBox(width: 6),
          Text(value, style: senseText(12, weight: FontWeight.w800, color: SenseColors.text(isDark))),
        ],
      ),
    );
  }

  void _openBubble(BuildContext context, _BubbleData b, bool isDark, PowerAnalyzerProvider provider) {
    if (b.appliance != null) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => DeviceDetailScreen(deviceId: b.appliance!.id)),
      );
      return;
    }
    final isAlwaysOn = b.id == '_always_on';
    final monthCost = b.watts * 24 * 30 / 1000 * provider.costPerKwh;
    showModalBottomSheet(
      context: context,
      backgroundColor: SenseColors.bg(isDark),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                DeviceIconBadge(icon: b.icon, color: b.color, size: 52),
                const SizedBox(width: 14),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(b.label, style: senseText(20, weight: FontWeight.w800, color: SenseColors.text(isDark))),
                    Text(formatWatts(b.watts), style: senseText(15, color: SenseColors.muted(isDark))),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              isAlwaysOn
                  ? 'Devices that never fully switch off: routers, set-top boxes, chargers and appliances on standby. '
                      'Estimated from the lowest steady power your home draws.'
                  : 'Power the app can\'t yet match to a known device. '
                      'Train your sensors to identify more devices over time.',
              style: senseText(14, color: SenseColors.muted(isDark), height: 1.5),
            ),
            if (isAlwaysOn) ...[
              const SizedBox(height: 16),
              Text(
                'Costs about ${provider.currencySymbol}${monthCost.toStringAsFixed(0)} per month',
                style: senseText(16, weight: FontWeight.w800, color: AppTheme.brandYellow),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BubbleData {
  final String id;
  final String label;
  final double watts;
  final Color color;
  final IconData icon;
  final TrackedAppliance? appliance;

  _BubbleData({
    required this.id,
    required this.label,
    required this.watts,
    required this.color,
    required this.icon,
    this.appliance,
  });
}

/// Packs bubbles (area ∝ watts) around the centre and animates changes.
class _BubbleField extends StatelessWidget {
  final List<_BubbleData> bubbles;
  final Size size;
  final ValueChanged<_BubbleData> onTap;

  const _BubbleField({required this.bubbles, required this.size, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final sorted = [...bubbles]..sort((a, b) => b.watts.compareTo(a.watts));
    final maxW = sorted.first.watts <= 0 ? 1.0 : sorted.first.watts;
    final maxR = math.min(size.width, size.height) * 0.26;
    const minR = 26.0;
    final placed = <String, Offset>{};
    final radii = <String, double>{};
    final center = Offset(size.width / 2, size.height / 2);

    for (final b in sorted) {
      final r = minR + (maxR - minR) * math.sqrt((b.watts / maxW).clamp(0.0, 1.0));
      radii[b.id] = r;
      Offset? spot;
      if (placed.isEmpty) {
        spot = center;
      } else {
        // walk outward on a spiral until the bubble fits
        for (double t = 0; t < 60 && spot == null; t += 0.12) {
          final dist = 6.0 * t;
          final ang = t * 2.4;
          final p = center + Offset(math.cos(ang) * dist, math.sin(ang) * dist * 0.8);
          if (p.dx - r < 6 || p.dx + r > size.width - 6 || p.dy - r < 6 || p.dy + r > size.height - 6) {
            continue;
          }
          final clash = placed.entries.any((e) => (e.value - p).distance < r + radii[e.key]! + 6);
          if (!clash) spot = p;
        }
      }
      if (spot != null) placed[b.id] = spot;
    }

    return Stack(
      children: [
        for (final b in sorted)
          if (placed[b.id] != null)
            AnimatedPositioned(
              key: ValueKey(b.id),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOutBack,
              left: placed[b.id]!.dx - radii[b.id]!,
              top: placed[b.id]!.dy - radii[b.id]!,
              width: radii[b.id]! * 2,
              height: radii[b.id]! * 2,
              child: NeuPressable(
                onTap: () => onTap(b),
                child: _Bubble(data: b, radius: radii[b.id]!),
              ),
            ),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  final _BubbleData data;
  final double radius;

  const _Bubble({required this.data, required this.radius});

  @override
  Widget build(BuildContext context) {
    final showName = radius >= 44;
    final showIcon = radius >= 32;
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-0.3, -0.4),
          radius: 0.95,
          colors: [
            Color.lerp(data.color, Colors.white, 0.18)!,
            data.color,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: data.color.withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: EdgeInsets.all(radius * 0.18),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showIcon) Icon(data.icon, color: const Color(0xFF0F1220), size: 22),
            if (showName)
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: radius * 1.4),
                child: Text(
                  data.label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: senseText(12, weight: FontWeight.w800, color: const Color(0xFF0F1220), height: 1.1),
                ),
              ),
            Text(
              formatWatts(data.watts),
              style: senseText(12, weight: FontWeight.w700, color: const Color(0xFF0F1220)),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  final DeviceEvent event;
  final bool isDark;

  const _TimelineRow({required this.event, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return NeuPressable(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => DeviceDetailScreen(deviceId: event.deviceId)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            DeviceIconBadge(
              icon: deviceIcon(event.iconName),
              color: event.color,
              active: event.turnedOn,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.name,
                    style: senseText(15, weight: FontWeight.w700, color: SenseColors.text(isDark)),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    event.turnedOn ? 'Turned on · ${formatWatts(event.watts)}' : 'Turned off',
                    style: senseText(13, color: event.turnedOn ? AppTheme.brandTeal : SenseColors.dim(isDark)),
                  ),
                ],
              ),
            ),
            Text(formatTime(event.time), style: senseText(12, color: SenseColors.dim(isDark))),
          ],
        ),
      ),
    );
  }
}
