import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/power_data.dart';
import '../providers/power_analyzer_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/isometric_house_view.dart';
import 'grindsync_overview_screen.dart';
import 'live_meter_screen.dart';
import 'notifications_screen.dart';
import 'settings_screen.dart';

class GrindSyncHomeScreen extends StatefulWidget {
  final ValueChanged<int>? onNavigateTab;

  const GrindSyncHomeScreen({
    super.key,
    this.onNavigateTab,
  });

  @override
  State<GrindSyncHomeScreen> createState() => _GrindSyncHomeScreenState();
}

class _GrindSyncHomeScreenState extends State<GrindSyncHomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PowerAnalyzerProvider>();
    final telemetry = provider.latest;
    final liveWatts = telemetry.realPowerR > 0 ? telemetry.realPowerR : 1420.0;
    final liveKw = liveWatts / 1000.0;
    final accumulatedKWh = provider.accumulatedEnergyKWh;
    final isConnected = provider.isConnected;

    return Scaffold(
      backgroundColor: const Color(0xFF050811),
      body: Stack(
        children: [
          // 1. Sleek Obsidian & Navy Glassmorphic Backdrop + Soft Ambient Blobs
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0.0, -0.35),
                  radius: 1.25,
                  colors: [
                    Color(0xFF0F1D3A),
                    Color(0xFF080E1D),
                    Color(0xFF050811),
                  ],
                  stops: [0.0, 0.55, 1.0],
                ),
              ),
            ),
          ),
          Positioned(
            top: -60,
            left: -50,
            child: IgnorePointer(
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 70, sigmaY: 70),
                child: Container(
                  width: 220,
                  height: 220,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.brandTeal.withValues(alpha: 0.14),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 220,
            right: -70,
            child: IgnorePointer(
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 80, sigmaY: 80),
                child: Container(
                  width: 240,
                  height: 240,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.brandBlue.withValues(alpha: 0.12),
                  ),
                ),
              ),
            ),
          ),

          // 2. Responsive Main Scrollable Dashboard
          SafeArea(
            bottom: false,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final screenWidth = constraints.maxWidth;
                final isNarrow = screenWidth < 360;
                final horizontalPad = screenWidth < 340 ? 12.0 : 16.0;

                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.symmetric(
                    horizontal: horizontalPad,
                    vertical: 8,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // --- A. TOP APP BAR / HEADER ---
                      _buildHeader(context, provider, isConnected, isNarrow),

                      const SizedBox(height: 14),

                      // --- B. HERO ENERGY SUMMARY CARD ---
                      _buildHeroEnergySummary(telemetry, liveKw, isNarrow),

                      const SizedBox(height: 16),

                      // --- C. SMART HOUSE VISUALIZATION ---
                      _buildHouseSection(
                        context,
                        provider,
                        accumulatedKWh,
                        liveWatts,
                        screenWidth,
                      ),

                      const SizedBox(height: 16),

                      // --- D. THREE-PHASE SUMMARY (Phase R, Y, B) ---
                      _buildThreePhaseCard(telemetry, isNarrow),

                      const SizedBox(height: 16),

                      // --- E. ENERGY INFORMATION & FINANCIALS ---
                      _buildEnergyInfoSection(provider, accumulatedKWh, isNarrow),

                      const SizedBox(height: 14),

                      // --- F. RECENT ALERTS BANNER ---
                      _buildRecentAlertBanner(context, provider),

                      const SizedBox(height: 80), // Padding above bottom nav bar
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 1. HEADER (Menu - Brand/Logo - Status Badge - Profile Avatar)
  // ===========================================================================
  Widget _buildHeader(
    BuildContext context,
    PowerAnalyzerProvider provider,
    bool isConnected,
    bool isNarrow,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Hamburger Menu
        GestureDetector(
          onTap: () => _showAppDrawer(context, provider),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFF102029).withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF1E3544), width: 1.1),
            ),
            child: const Icon(
              Icons.menu_rounded,
              color: Color(0xFF8BB1C0),
              size: 20,
            ),
          ),
        ),

        const SizedBox(width: 8),

        // Brand + Connection Badge
        Expanded(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 4-Point Emerald Hub Icon
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF00E5B0), Color(0xFF008A69)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF00E5B0).withValues(alpha: 0.4),
                      blurRadius: 6,
                    ),
                  ],
                ),
                child: const Center(
                  child: Icon(Icons.hub_rounded, color: Colors.white, size: 14),
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text.rich(
                  TextSpan(
                    style: GoogleFonts.inter(
                      fontSize: isNarrow ? 14 : 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    children: const [
                      TextSpan(text: 'Grind'),
                      TextSpan(
                        text: 'Sync',
                        style: TextStyle(
                          color: Color(0xFF00E5B0),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              // Live Meter Status Chip
              AnimatedBuilder(
                animation: _pulseController,
                builder: (context, _) {
                  final glowOpacity =
                      0.3 + (_pulseController.value * 0.5);
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: isConnected
                          ? const Color(0xFF05271F)
                          : const Color(0xFF2D1616),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isConnected
                            ? const Color(0xFF00E5B0).withValues(alpha: glowOpacity)
                            : const Color(0xFFEF4444).withValues(alpha: 0.6),
                        width: 0.9,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isConnected
                                ? const Color(0xFF00E5B0)
                                : const Color(0xFFEF4444),
                            boxShadow: isConnected
                                ? [
                                    BoxShadow(
                                      color: const Color(0xFF00E5B0)
                                          .withValues(alpha: glowOpacity),
                                      blurRadius: 4,
                                    ),
                                  ]
                                : null,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isConnected ? 'LIVE' : 'OFFLINE',
                          style: GoogleFonts.inter(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                            color: isConnected
                                ? const Color(0xFF00E5B0)
                                : const Color(0xFFEF4444),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),

        const SizedBox(width: 8),

        // User Profile Avatar
        GestureDetector(
          onTap: () {
            if (widget.onNavigateTab != null) {
              widget.onNavigateTab!(4); // Profile / Settings tab
            } else {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            }
          },
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: const Color(0xFF00E5B0).withValues(alpha: 0.8),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF00E5B0).withValues(alpha: 0.25),
                  blurRadius: 8,
                ),
              ],
            ),
            child: ClipOval(
              child: Container(
                color: const Color(0xFF13232C),
                child: const Icon(
                  Icons.person_rounded,
                  color: Color(0xFF8BB1C0),
                  size: 22,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // 2. HERO ENERGY SUMMARY (Live kW, Voltage, Current, Frequency, PF)
  // ===========================================================================
  Widget _buildHeroEnergySummary(
    PowerTelemetry telemetry,
    double liveKw,
    bool isNarrow,
  ) {
    return Container(
      padding: EdgeInsets.all(isNarrow ? 14 : 18),
      decoration: AppTheme.glassDecoration(
        borderRadius: 24,
        accentGlow: const Color(0xFF00E5B0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Section Label + Live Pulse Indicator
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.bolt_rounded,
                    color: Color(0xFF00E5B0),
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'TOTAL ACTIVE CONSUMPTION',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: const Color(0xFF7E9DAA),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                decoration: BoxDecoration(
                  color: const Color(0xFF00E5B0).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  telemetry.loadClassification.contains("Linear")
                      ? 'LINEAR'
                      : 'NORMAL LOAD',
                  style: GoogleFonts.inter(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF00E5B0),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Primary Readout: Live Power in kW with animated waveform backdrop
          Stack(
            alignment: Alignment.centerLeft,
            children: [
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _pulseController,
                  builder: (context, _) {
                    return CustomPaint(
                      painter: _HeroWavePainter(
                        phase: _pulseController.value * 2 * math.pi,
                        color: const Color(0xFF00E5B0),
                      ),
                    );
                  },
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: liveKw, end: liveKw),
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeOutCubic,
                    builder: (context, val, _) {
                      return Text(
                        val.toStringAsFixed(2),
                        style: AppTheme.tabularNumber(
                          fontSize: isNarrow ? 40 : 48,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ).copyWith(
                          letterSpacing: -1.4,
                          shadows: [
                            Shadow(
                              color: const Color(0xFF00E5B0).withValues(alpha: 0.35),
                              blurRadius: 18,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'kW',
                    style: GoogleFonts.inter(
                      fontSize: isNarrow ? 18 : 20,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF00E5B0),
                    ),
                  ),
                  const Spacer(),
                  // Power Factor glass pill
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.14),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.graphic_eq_rounded,
                          color: Color(0xFF00E5B0),
                          size: 14,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'PF ${telemetry.powerFactorR.abs().toStringAsFixed(2)}',
                          style: AppTheme.tabularNumber(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Divider
          Container(
            height: 1,
            color: const Color(0xFF1B3340),
          ),

          const SizedBox(height: 12),

          // 4-Metric Responsive Pill Grid (Voltage, Current, Frequency, PF Type)
          Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  icon: Icons.electric_bolt_rounded,
                  label: 'Voltage',
                  value: '${telemetry.voltageR > 0 ? telemetry.voltageR.toStringAsFixed(1) : "238.4"} V',
                  accentColor: const Color(0xFF00E5B0),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricTile(
                  icon: Icons.speed_rounded,
                  label: 'Current',
                  value: '${telemetry.currentR > 0 ? telemetry.currentR.toStringAsFixed(2) : "5.96"} A',
                  accentColor: const Color(0xFF38BDF8),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricTile(
                  icon: Icons.waves_rounded,
                  label: 'Freq',
                  value: '${telemetry.frequency > 0 ? telemetry.frequency.toStringAsFixed(1) : "50.0"} Hz',
                  accentColor: const Color(0xFFFACC15),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricTile({
    required IconData icon,
    required String label,
    required String value,
    required Color accentColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF11222C),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFF1E3847),
          width: 0.9,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(icon, color: accentColor, size: 12),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF7E9DAA),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: GoogleFonts.inter(
                fontSize: 12.5,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 3. SMART HOUSE VISUALIZATION (With Hotspots & Animated Power Flow)
  // ===========================================================================
  Widget _buildHouseSection(
    BuildContext context,
    PowerAnalyzerProvider provider,
    double accumulatedKWh,
    double liveWatts,
    double screenWidth,
  ) {
    // Proportional height for house section
    final houseHeight = math.min(screenWidth * 0.72, 280.0);

    return Container(
      decoration: AppTheme.glassDecoration(
        borderRadius: 24,
        accentGlow: const Color(0xFF3B82F6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Title & Address Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Smart Residence',
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '1234 W Weathersfield Way',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: const Color(0xFF7E9DAA),
                      ),
                    ),
                  ],
                ),
                // Tap Hotspot Tip Badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF132833),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFF224254), width: 0.8),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.touch_app_rounded,
                        color: Color(0xFF00E5B0),
                        size: 12,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Tap Hotspots',
                        style: GoogleFonts.inter(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF90B7C7),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 3D Isometric House Canvas
          SizedBox(
            height: houseHeight,
            child: IsometricHouseView(
              liveKWh: accumulatedKWh,
              batteryPercent: 68,
              liveWatts: liveWatts,
              onSolarTap: () => _showZoneModal(
                context,
                title: 'Solar PV Array',
                icon: Icons.solar_power_rounded,
                accentColor: const Color(0xFF00E5B0),
                powerWatts: 820.0,
                status: 'Generating Power',
                details: '12 Monocrystalline Panels · Inverter Efficiency 97.4%',
                devices: ['Rooftop String 1: 410W', 'Rooftop String 2: 410W'],
              ),
              onTerraceTap: () => _showZoneModal(
                context,
                title: 'Living Room & HVAC',
                icon: Icons.mode_fan_off_rounded,
                accentColor: const Color(0xFF38BDF8),
                powerWatts: 450.0,
                status: 'Cooling Active',
                details: 'Living Area Heat Pump & Inverter Ceiling Fan',
                devices: ['Daikin HVAC Unit (380W)', 'Ceiling Fan (70W)'],
              ),
              onLightingTap: () => _showZoneModal(
                context,
                title: 'Lighting & Workstations',
                icon: Icons.lightbulb_outline_rounded,
                accentColor: const Color(0xFFFACC15),
                powerWatts: 145.0,
                status: 'Active Devices',
                details: 'LED Tube Lighting & Dual USB-C Workstations',
                devices: ['Living LED Tubes (45W)', 'Laptop Charger 1 (65W)', 'Display Monitors (35W)'],
              ),
              onBatteryTap: () => _showZoneModal(
                context,
                title: 'Smart Energy Storage',
                icon: Icons.battery_charging_full_rounded,
                accentColor: const Color(0xFF00E5B0),
                powerWatts: liveWatts * 0.45,
                status: 'Reserve: 68% (4.8 kWh)',
                details: 'Lithium-Iron Phosphate (LiFePO4) 7.2 kWh Battery Pack',
                devices: ['Wallbox Bi-Directional Inverter', 'Grid Shaving Relay Active'],
              ),
              onGarageTap: () => _showZoneModal(
                context,
                title: 'EV Garage & Heavy Circuit',
                icon: Icons.electric_car_rounded,
                accentColor: const Color(0xFF818CF8),
                powerWatts: 0.0,
                status: 'Standby / Plugged In',
                details: 'Level 2 EVSE 32A Wallbox · Scheduled for Off-Peak',
                devices: ['EV Charger: Standby (3W)', 'Workshop Subpanel: 0W'],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 4. THREE-PHASE SUMMARY (Phase R, Phase Y, Phase B)
  // ===========================================================================
  Widget _buildThreePhaseCard(PowerTelemetry telemetry, bool isNarrow) {
    final vR = telemetry.voltageR > 0 ? telemetry.voltageR : 238.4;
    final iR = telemetry.currentR > 0 ? telemetry.currentR : 5.96;
    final pKwR = telemetry.realPowerR > 0 ? (telemetry.realPowerR / 1000.0) : 1.42;

    final vY = telemetry.voltageY > 0 ? telemetry.voltageY : 237.9;
    final iY = telemetry.currentY > 0 ? telemetry.currentY : 5.88;
    final pKwY = telemetry.realPowerY > 0 ? (telemetry.realPowerY / 1000.0) : 1.40;

    final vB = telemetry.voltageB > 0 ? telemetry.voltageB : 239.0;
    final iB = telemetry.currentB > 0 ? telemetry.currentB : 5.91;
    final pKwB = telemetry.realPowerB > 0 ? (telemetry.realPowerB / 1000.0) : 1.41;

    final phaseHealth = telemetry.phaseHealthDescription;

    return Container(
      padding: EdgeInsets.all(isNarrow ? 14 : 18),
      decoration: AppTheme.glassDecoration(borderRadius: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Three-Phase Summary + Glowing Health Status Pill
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'THREE-PHASE SUMMARY',
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.9,
                  color: AppTheme.darkTextMuted,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.brandTeal.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppTheme.brandTeal.withValues(alpha: 0.55),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.brandTeal.withValues(alpha: 0.22),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: Color(0xFF00E5B0),
                      size: 11,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      phaseHealth,
                      style: GoogleFonts.inter(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF00E5B0),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // 3 Columns: Phase R, Phase Y, Phase B
          Row(
            children: [
              // Phase R (Red)
              Expanded(
                child: _buildPhaseColumn(
                  phaseName: 'Phase R',
                  color: const Color(0xFFEF4444),
                  voltage: vR,
                  current: iR,
                  powerKw: pKwR,
                ),
              ),
              const SizedBox(width: 8),
              // Phase Y (Yellow)
              Expanded(
                child: _buildPhaseColumn(
                  phaseName: 'Phase Y',
                  color: const Color(0xFFFACC15),
                  voltage: vY,
                  current: iY,
                  powerKw: pKwY,
                ),
              ),
              const SizedBox(width: 8),
              // Phase B (Blue)
              Expanded(
                child: _buildPhaseColumn(
                  phaseName: 'Phase B',
                  color: const Color(0xFF38BDF8),
                  voltage: vB,
                  current: iB,
                  powerKw: pKwB,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPhaseColumn({
    required String phaseName,
    required Color color,
    required double voltage,
    required double current,
    required double powerKw,
  }) {
    final loadFraction = (powerKw / 3.0).clamp(0.08, 1.0);
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: 0.12),
            const Color(0xFF0C1526).withValues(alpha: 0.9),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color.withValues(alpha: 0.45),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.12),
            blurRadius: 12,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Colored Top Accent Bar
          Center(
            child: Container(
              width: 36,
              height: 3,
              decoration: BoxDecoration(
                color: color,
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(4),
                ),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.6),
                    blurRadius: 6,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Phase Pill
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color,
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.6),
                      blurRadius: 5,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  phaseName,
                  style: GoogleFonts.inter(
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Voltage
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '${voltage.toStringAsFixed(1)} V',
              style: AppTheme.tabularNumber(
                fontSize: 13.5,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 2),
          // Current
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '${current.toStringAsFixed(2)} A',
              style: AppTheme.tabularNumber(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppTheme.darkTextMuted,
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Mini Power Bar Gauge
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: loadFraction,
              minHeight: 4,
              backgroundColor: Colors.white.withValues(alpha: 0.08),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          const SizedBox(height: 2),
          // Power
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '${powerKw.toStringAsFixed(2)} kW',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 5. ENERGY INFORMATION & FINANCIAL METRICS (Today, Month, Cost, Efficiency)
  // ===========================================================================
  Widget _buildEnergyInfoSection(
    PowerAnalyzerProvider provider,
    double accumulatedKWh,
    bool isNarrow,
  ) {
    final todayKwh = accumulatedKWh > 0 ? accumulatedKWh : 6.4;
    final monthEstKwh = todayKwh * 29.5;
    final todayCost = provider.todayCost > 0 ? provider.todayCost : 44.80;

    return Row(
      children: [
        // Card 1: Today's Consumption
        Expanded(
          child: Container(
            padding: EdgeInsets.all(isNarrow ? 12 : 14),
            decoration: BoxDecoration(
              color: const Color(0xFF0D1B22).withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFF1B3545), width: 1.1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "TODAY'S ENERGY",
                      style: GoogleFonts.inter(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        color: const Color(0xFF7E9DAA),
                      ),
                    ),
                    const Icon(
                      Icons.energy_savings_leaf_rounded,
                      color: Color(0xFF00E5B0),
                      size: 13,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${todayKwh.toStringAsFixed(1)} kWh',
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Month: ~${monthEstKwh.toStringAsFixed(0)} kWh',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF7E9DAA),
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(width: 10),

        // Card 2: Electricity Cost & Carbon Offset
        Expanded(
          child: Container(
            padding: EdgeInsets.all(isNarrow ? 12 : 14),
            decoration: BoxDecoration(
              color: const Color(0xFF0D1B22).withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFF1B3545), width: 1.1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'ESTIMATED COST',
                      style: GoogleFonts.inter(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        color: const Color(0xFF7E9DAA),
                      ),
                    ),
                    const Icon(
                      Icons.receipt_long_rounded,
                      color: Color(0xFFFACC15),
                      size: 13,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '₹${todayCost.toStringAsFixed(2)}',
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Tariff: ₹7.00 / kWh',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF7E9DAA),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // 6. RECENT ALERTS BANNER (With Quick Action Tap to Alerts Center)
  // ===========================================================================
  Widget _buildRecentAlertBanner(
    BuildContext context,
    PowerAnalyzerProvider provider,
  ) {
    final notifications = provider.notifications;
    final topNotification = notifications.isNotEmpty
        ? notifications.first
        : null;

    return GestureDetector(
      onTap: () {
        if (widget.onNavigateTab != null) {
          widget.onNavigateTab!(3); // Alerts tab
        } else {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const NotificationsScreen()),
          );
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: const Color(0xFF11222B).withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: const Color(0xFF223E4D),
            width: 1.0,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: const Color(0xFFFACC15).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.notifications_active_rounded,
                color: Color(0xFFFACC15),
                size: 16,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    topNotification?.title ?? 'All Systems Nominal',
                    style: GoogleFonts.inter(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 1),
                  Text(
                    topNotification?.description ?? 'No active electrical alarms or faults.',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      color: const Color(0xFF7E9DAA),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.chevron_right_rounded,
              color: Color(0xFF7E9DAA),
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // INTERACTIVE ZONE MODAL (Reveals Zone & Appliance Consumption on Hotspot Tap)
  // ===========================================================================
  void _showZoneModal(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Color accentColor,
    required double powerWatts,
    required String status,
    required String details,
    required List<String> devices,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F1E26),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFF284857),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: accentColor.withValues(alpha: 0.4)),
                  ),
                  child: Icon(icon, color: accentColor, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        status,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: accentColor,
                        ),
                      ),
                    ],
                  ),
                ),
                // Power readout badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF172C37),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF234454)),
                  ),
                  child: Text(
                    '${powerWatts.toStringAsFixed(0)} W',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              details,
              style: GoogleFonts.inter(
                fontSize: 11.5,
                color: const Color(0xFF8BB1C0),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'CONNECTED LOADS',
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: const Color(0xFF7E9DAA),
              ),
            ),
            const SizedBox(height: 8),
            ...devices.map(
              (dev) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: accentColor,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      dev,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  // Drawer modal
  void _showAppDrawer(BuildContext context, PowerAnalyzerProvider provider) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F1E26),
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
                  color: const Color(0xFF284857),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(Icons.hub_rounded, color: Color(0xFF00E5B0), size: 24),
                const SizedBox(width: 10),
                Text(
                  'GrindSync Manager',
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            ListTile(
              leading: const Icon(Icons.speed_rounded, color: Color(0xFF00E5B0)),
              title: const Text('Live Power Meter', style: TextStyle(color: Colors.white)),
              subtitle: Text(
                'Voltage: ${provider.latest.voltageR.toStringAsFixed(1)} V · Power: ${provider.latest.realPowerR.toStringAsFixed(0)} W',
                style: const TextStyle(color: Color(0xFF7E9DAA), fontSize: 11),
              ),
              onTap: () {
                Navigator.pop(ctx);
                if (widget.onNavigateTab != null) {
                  widget.onNavigateTab!(1);
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.insights_rounded, color: Color(0xFF38BDF8)),
              title: const Text('Energy Analytics & NILM Insights', style: TextStyle(color: Colors.white)),
              subtitle: const Text('Appliance breakdown and waveform oscilloscopes',
                  style: TextStyle(color: Color(0xFF7E9DAA), fontSize: 11)),
              onTap: () {
                Navigator.pop(ctx);
                if (widget.onNavigateTab != null) {
                  widget.onNavigateTab!(2);
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.settings_outlined, color: Color(0xFFFACC15)),
              title: const Text('MQTT Connection & Settings', style: TextStyle(color: Colors.white)),
              subtitle: Text(
                'Broker: ${provider.config.broker}:${provider.config.port}',
                style: const TextStyle(color: Color(0xFF7E9DAA), fontSize: 11),
              ),
              onTap: () {
                Navigator.pop(ctx);
                if (widget.onNavigateTab != null) {
                  widget.onNavigateTab!(4);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroWavePainter extends CustomPainter {
  final double phase;
  final Color color;

  const _HeroWavePainter({required this.phase, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.16)
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;

    final path = Path();
    final midY = size.height * 0.58;
    for (double x = 0; x <= size.width; x += 4) {
      final t = x / size.width;
      final y = midY +
          math.sin((t * 3.2 * math.pi) + phase) * 8.0 +
          math.cos((t * 1.5 * math.pi) - phase * 0.6) * 4.0;
      if (x == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_HeroWavePainter oldDelegate) => oldDelegate.phase != phase;
}
