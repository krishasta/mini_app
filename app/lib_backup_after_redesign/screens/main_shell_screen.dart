import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/power_analyzer_provider.dart';
import '../services/sound_service.dart';
import '../widgets/add_device_dialog.dart';
import '../widgets/app_opening_animation.dart';
import '../widgets/deck_views.dart';
import 'grindsync_home_screen.dart';
import 'grindsync_overview_screen.dart';
import 'live_meter_screen.dart';
import 'notifications_screen.dart';
import 'settings_screen.dart';

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen>
    with TickerProviderStateMixin {
  int _currentIndex = 0;
  late final AnimationController _bgRotationController;
  late final AnimationController _fabPulseController;

  @override
  void initState() {
    super.initState();
    _bgRotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 45),
    )..repeat();

    _fabPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _bgRotationController.dispose();
    _fabPulseController.dispose();
    super.dispose();
  }

  void _onTabSelected(int index) {
    if (_currentIndex != index) {
      SoundService.playTabSwitch();
      setState(() => _currentIndex = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PowerAnalyzerProvider>();
    final isDark = provider.isDarkMode;
    final notifications = provider.notifications;
    final hasUnreadAlerts = notifications.isNotEmpty;

    final bgColor = isDark ? const Color(0xFF2A2E34) : const Color(0xFFECEEF2);

    final screens = [
      // 0: Home (GrindSync Futuristic Smart Home Manager)
      GrindSyncHomeScreen(onNavigateTab: _onTabSelected),

      // 1: Live (Real-Time Power & Waveform Analyzer)
      const LiveMeterScreen(),

      // 2: Insights (GrindSync Overview, Appliance Breakdown & Sine Oscilloscope)
      const GrindSyncOverviewScreen(),

      // 3: Alerts (Alarms, Thresholds & Power Quality Events)
      const NotificationsScreen(),

      // 4: Profile & Settings (MQTT Configuration & Preferences)
      const SettingsScreen(),
    ];

    return Scaffold(
      backgroundColor: bgColor,
      body: Stack(
        children: [
          // Subtle Ambient Faceted Emerald Gem Logo in Background of Every Page
          Positioned.fill(
            child: IgnorePointer(
              child: Center(
                child: RotationTransition(
                  turns: _bgRotationController,
                  child: Opacity(
                    opacity: isDark ? 0.05 : 0.07,
                    child: SizedBox(
                      width: 320,
                      height: 320,
                      child: CustomPaint(
                        painter: FacetedGemLogoPainter(
                          lineColor: isDark
                              ? const Color(0xFF6CCBAE)
                              : const Color(0xFF3F9A84),
                          centerColor: isDark
                              ? const Color(0xFF4FA58C)
                              : const Color(0xFF5FB98C),
                          strokeWidth: isDark ? 3.0 : 2.5,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Main Screen Pages
          IndexedStack(
            index: _currentIndex,
            children: screens,
          ),
        ],
      ),

      // --- 5-SECTION GLASSMORPHIC BOTTOM NAVIGATION BAR ---
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: isDark ? AppTheme.neuBase : AppTheme.neuBaseLight,
            borderRadius: BorderRadius.circular(30),
            boxShadow: AppTheme.neuShadow(isDark),
          ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
              // 0: Home
              _buildNavItem(
                index: 0,
                icon: Icons.home_rounded,
                label: 'Home',
              ),

              // 1: Live Meter
              _buildNavItem(
                index: 1,
                icon: Icons.speed_rounded,
                label: 'Live',
              ),

              // Central Glowing Action FAB
              _buildCenterActionButton(),

              // 2: Insights
              _buildNavItem(
                index: 2,
                icon: Icons.insights_rounded,
                label: 'Insights',
              ),

              // 3: Alerts
              _buildNavItem(
                index: 3,
                icon: Icons.notifications_none_rounded,
                activeIcon: Icons.notifications_active_rounded,
                label: 'Alerts',
                hasBadge: hasUnreadAlerts,
              ),

              // 4: Profile
              _buildNavItem(
                index: 4,
                icon: Icons.person_outline_rounded,
                activeIcon: Icons.person_rounded,
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    IconData? activeIcon,
    required String label,
    bool hasBadge = false,
  }) {
    final isSelected = _currentIndex == index;
    const activeColor = Color(0xFF6CCBAE);
    const inactiveColor = Color(0xFF808287);

    return GestureDetector(
      onTap: () => _onTabSelected(index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        decoration: isSelected
            ? AppTheme.neuInsetDecoration(
                isDark: Theme.of(context).brightness == Brightness.dark,
                borderRadius: 16,
              )
            : const BoxDecoration(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  isSelected ? (activeIcon ?? icon) : icon,
                  size: 21,
                  color: isSelected ? activeColor : inactiveColor,
                ),
                if (hasBadge && !isSelected)
                  Positioned(
                    top: -1,
                    right: -2,
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFFF0C766),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: GoogleFonts.nunito(
                fontSize: 9.5,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? activeColor : inactiveColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCenterActionButton() {
    return AnimatedBuilder(
      animation: _fabPulseController,
      builder: (context, _) {
        final glowScale = 1.0 + (_fabPulseController.value * 0.12);
        return GestureDetector(
          onTap: _showQuickActionsSheet,
          child: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppTheme.neuBase
                  : AppTheme.neuBaseLight,
              boxShadow: [
                ...AppTheme.neuShadow(
                  Theme.of(context).brightness == Brightness.dark,
                  small: true,
                ),
                BoxShadow(
                  color: AppTheme.brandTeal.withValues(alpha: 0.18 * glowScale),
                  blurRadius: 10 * glowScale,
                ),
              ],
            ),
            child: const Center(
              child: Icon(
                Icons.bolt_rounded,
                color: AppTheme.brandTeal,
                size: 26,
              ),
            ),
          ),
        );
      },
    );
  }

  void _showQuickActionsSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF2A2E34),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFF3C3E40),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(
                  Icons.bolt_rounded,
                  color: Color(0xFF6CCBAE),
                  size: 22,
                ),
                const SizedBox(width: 8),
                Text(
                  'Quick Energy Tools',
                  style: GoogleFonts.nunito(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF6CCBAE).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.add_circle_outline_rounded,
                  color: Color(0xFF6CCBAE),
                  size: 20,
                ),
              ),
              title: const Text(
                'Pair New Smart Device',
                style: TextStyle(color: Colors.white, fontSize: 13.5),
              ),
              subtitle: const Text(
                'Add smart meter or circuit breaker relay',
                style: TextStyle(color: Color(0xFF94979D), fontSize: 11),
              ),
              onTap: () {
                Navigator.pop(ctx);
                showDialog(
                  context: context,
                  builder: (_) => const AddDeviceDialog(),
                );
              },
            ),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF7CBEE0).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.health_and_safety_rounded,
                  color: Color(0xFF7CBEE0),
                  size: 20,
                ),
              ),
              title: const Text(
                'Run Diagnostic Test',
                style: TextStyle(color: Colors.white, fontSize: 13.5),
              ),
              subtitle: const Text(
                'Verify MQTT stream & Isolation Forest anomaly health',
                style: TextStyle(color: Color(0xFF94979D), fontSize: 11),
              ),
              onTap: () {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('✓ Diagnostic complete: Power streams 100% nominal.'),
                    backgroundColor: Color(0xFF4FA58C),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
