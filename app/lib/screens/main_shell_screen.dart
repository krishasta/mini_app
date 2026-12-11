import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/power_analyzer_provider.dart';
import '../services/sound_service.dart';
import '../theme/app_theme.dart';
import 'sense/dashboard_screen.dart';
import 'sense/devices_screen.dart';
import 'sense/meter_screen.dart';
import 'sense/now_screen.dart';
import 'settings_screen.dart';

/// App shell with five tabs: Now, Dashboard, Meter, Devices, Settings.
class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _currentIndex = 0;

  static const _tabs = [
    (icon: Icons.bubble_chart_outlined, active: Icons.bubble_chart_rounded, label: 'Now'),
    (icon: Icons.dashboard_outlined, active: Icons.dashboard_rounded, label: 'Dashboard'),
    (icon: Icons.show_chart_rounded, active: Icons.show_chart_rounded, label: 'Meter'),
    (icon: Icons.devices_other_outlined, active: Icons.devices_other_rounded, label: 'Devices'),
    (icon: Icons.settings_outlined, active: Icons.settings_rounded, label: 'Settings'),
  ];

  void _onTabSelected(int index) {
    if (_currentIndex != index) {
      SoundService.playTabSwitch();
      setState(() => _currentIndex = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.select<PowerAnalyzerProvider, bool>((p) => p.isDarkMode);
    final bg = isDark ? AppTheme.neuBase : AppTheme.neuBaseLight;

    return Scaffold(
      backgroundColor: bg,
      extendBody: false,
      body: IndexedStack(
        index: _currentIndex,
        children: const [
          NowScreen(),
          SenseDashboardScreen(),
          MeterScreen(),
          DevicesScreen(),
          SettingsScreen(),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(30),
            boxShadow: AppTheme.neuShadow(isDark),
          ),
          child: Row(
            children: [
              for (int i = 0; i < _tabs.length; i++)
                Expanded(child: _navItem(i, isDark)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem(int index, bool isDark) {
    final tab = _tabs[index];
    final selected = index == _currentIndex;
    final color = selected ? AppTheme.brandTeal : AppTheme.getTextDim(isDark);
    return NeuPressable(
      onTap: () => _onTabSelected(index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(vertical: 7),
        decoration: selected
            ? AppTheme.neuInsetDecoration(isDark: isDark, borderRadius: 18)
            : const BoxDecoration(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(selected ? tab.active : tab.icon, size: 22, color: color),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                tab.label,
                style: GoogleFonts.nunito(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
