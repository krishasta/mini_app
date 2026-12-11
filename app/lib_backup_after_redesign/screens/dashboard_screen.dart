import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/power_analyzer_provider.dart';
import '../services/mqtt_service.dart';
import '../widgets/deck_views.dart';
import '../widgets/smart_home_dashboard.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _viewMode = 0; // 0: Smart Home Hero, 1: Treemap Load Grid

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<PowerAnalyzerProvider>();
      if (provider.connectionStatus == ConnectionStatus.disconnected) {
        provider.connect();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PowerAnalyzerProvider>();
    final isDark = provider.isDarkMode;
    final appliances = provider.appliances;

    final cardBg = isDark ? const Color(0xFF2A2E34) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF33383F) : const Color(0xFFEDEDED);
    final textMain = isDark ? Colors.white : const Color(0xFF2A2E34);
    final textMuted = isDark ? const Color(0xFF9EA1A8) : const Color(0xFF7F8287);
    final accentGold = const Color(0xFFEEC074);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Segmented View Mode Toggle: [Smart Home] | [Device Treemap]
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: AppTheme.neuRaised,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _viewMode = 0),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: _viewMode == 0
                                ? (isDark ? const Color(0xFF33383F) : accentGold.withValues(alpha: 0.2))
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: AppTheme.neuRaised,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.home_rounded,
                                size: 16,
                                color: _viewMode == 0 ? (_viewMode == 0 && isDark ? Colors.white : const Color(0xFFD19A4E)) : textMuted,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Smart Home',
                                style: GoogleFonts.nunito(
                                  fontSize: 12,
                                  fontWeight: _viewMode == 0 ? FontWeight.bold : FontWeight.w500,
                                  color: _viewMode == 0 ? textMain : textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _viewMode = 1),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: _viewMode == 1
                                ? (isDark ? const Color(0xFF33383F) : accentGold.withValues(alpha: 0.2))
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: AppTheme.neuRaised,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.grid_view_rounded,
                                size: 16,
                                color: _viewMode == 1 ? (_viewMode == 1 && isDark ? Colors.white : const Color(0xFFD19A4E)) : textMuted,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Device Loads',
                                style: GoogleFonts.nunito(
                                  fontSize: 12,
                                  fontWeight: _viewMode == 1 ? FontWeight.bold : FontWeight.w500,
                                  color: _viewMode == 1 ? textMain : textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Active View: Smart Home Hero or Treemap Deck
              if (_viewMode == 0)
                const SmartHomeDashboardView()
              else
                TreemapView(
                  appliances: appliances,
                  energyScore: provider.energyScore,
                  streakDays: provider.streakDays,
                  isDark: isDark,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PulsingBeaconRing extends StatefulWidget {
  @override
  State<_PulsingBeaconRing> createState() => _PulsingBeaconRingState();
}

class _PulsingBeaconRingState extends State<_PulsingBeaconRing> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();

    _scaleAnimation = Tween<double>(begin: 1.0, end: 2.4).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutQuad),
    );

    _opacityAnimation = Tween<double>(begin: 0.8, end: 0.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutQuad),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF6CCBAE).withValues(alpha: _opacityAnimation.value),
            ),
          ),
        );
      },
    );
  }
}

