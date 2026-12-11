import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/sound_service.dart';

/// Interactive 3D-style Isometric Smart Residence drawn in crisp vector CustomPaint.
/// Features a glowing rotating energy platform, drag-to-tilt 3D parallax,
/// animated energy flow particles (Solar -> Battery -> House), and pulsing hotspots.
class IsometricHouseView extends StatefulWidget {
  final bool zoomed;
  final double? liveKWh;
  final int batteryPercent;
  final double liveWatts;
  final VoidCallback? onBatteryTap;
  final VoidCallback? onSolarTap;
  final VoidCallback? onGarageTap;
  final VoidCallback? onTerraceTap;
  final VoidCallback? onLightingTap;

  const IsometricHouseView({
    super.key,
    this.zoomed = false,
    this.liveKWh,
    this.batteryPercent = 68,
    this.liveWatts = 1420.0,
    this.onBatteryTap,
    this.onSolarTap,
    this.onGarageTap,
    this.onTerraceTap,
    this.onLightingTap,
  });

  @override
  State<IsometricHouseView> createState() => _IsometricHouseViewState();
}

class _IsometricHouseViewState extends State<IsometricHouseView>
    with TickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final AnimationController _tiltResetController;

  Offset _tiltOffset = Offset.zero;
  Offset _tiltStart = Offset.zero;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..repeat();

    _tiltResetController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    )..addListener(() {
        setState(() {
          final t = Curves.easeOutCubic.transform(_tiltResetController.value);
          _tiltOffset = Offset.lerp(_tiltStart, Offset.zero, t) ?? Offset.zero;
        });
      });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _tiltResetController.dispose();
    super.dispose();
  }

  void _onPanUpdate(DragUpdateDetails details) {
    _tiltResetController.stop();
    setState(() {
      _tiltOffset = Offset(
        (_tiltOffset.dx + details.delta.dx * 0.35).clamp(-18.0, 18.0),
        (_tiltOffset.dy + details.delta.dy * 0.25).clamp(-12.0, 12.0),
      );
    });
  }

  void _onPanEnd(DragEndDetails _) {
    _tiltStart = _tiltOffset;
    _tiltResetController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final flowSpeed = (widget.liveWatts / 1500.0).clamp(0.5, 2.2);

    return GestureDetector(
      onPanUpdate: _onPanUpdate,
      onPanEnd: _onPanEnd,
      child: AnimatedBuilder(
        animation: _pulseController,
        builder: (context, _) {
          return LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              final h = constraints.maxHeight;
              final scale = widget.zoomed ? 1.18 : 1.0;

              return Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  // 1. Soft radial glow behind the house (no hard edges)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            center: const Alignment(0.0, 0.05),
                            radius: 0.65,
                            colors: [
                              const Color(0xFF6CCBAE).withValues(alpha: 0.14),
                              const Color(0xFF6E9EEB).withValues(alpha: 0.07),
                              Colors.transparent,
                            ],
                            stops: const [0.0, 0.5, 1.0],
                          ),
                        ),
                      ),
                    ),
                  ),

                  // 2. Glowing Rotating Energy Platform + Realistic 3D House Image + Flow Particles
                  Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.0012)
                      ..rotateX(-_tiltOffset.dy * 0.012)
                      ..rotateY(_tiltOffset.dx * 0.012)
                      ..scale(scale, scale, 1.0),
                    child: SizedBox(
                      width: w,
                      height: h,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Rotating energy platform underneath
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _EnergyPlatformPainter(
                                progress: _pulseController.value,
                                tilt: _tiltOffset,
                              ),
                            ),
                          ),
                          // Realistic 3D house render with seamless radial edge fade
                          ShaderMask(
                            shaderCallback: (Rect bounds) {
                              return const RadialGradient(
                                center: Alignment.center,
                                radius: 0.72,
                                colors: [
                                  Colors.white,
                                  Colors.white,
                                  Colors.transparent,
                                ],
                                stops: [0.0, 0.64, 1.0],
                              ).createShader(bounds);
                            },
                            blendMode: BlendMode.dstIn,
                            child: Image.asset(
                              'assets/images/grindsync_house.png',
                              width: w * 0.92,
                              height: h * 0.92,
                              fit: BoxFit.contain,
                              filterQuality: FilterQuality.high,
                              isAntiAlias: true,
                            ),
                          ),
                          // Animated energy flow particles
                          Positioned.fill(
                            child: IgnorePointer(
                              child: CustomPaint(
                                painter: _EnergyFlowPainter(
                                  progress: _pulseController.value,
                                  flowSpeed: flowSpeed,
                                  tilt: _tiltOffset,
                                  isPowered: widget.liveWatts > 50,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // 3. Attached Pulsing Hotspots (preserving all callbacks)
                  if (!widget.zoomed) ...[
                    // Solar (Roof)
                    _buildHotspot(
                      left: w * 0.45 + _tiltOffset.dx * 0.35,
                      top: h * 0.16 + _tiltOffset.dy * 0.35,
                      icon: Icons.solar_power_rounded,
                      label: 'SOLAR',
                      color: const Color(0xFF6CCBAE),
                      onTap: widget.onSolarTap,
                    ),
                    // Lights (Living Room)
                    _buildHotspot(
                      left: w * 0.38 + _tiltOffset.dx * 0.25,
                      top: h * 0.43 + _tiltOffset.dy * 0.25,
                      icon: Icons.lightbulb_rounded,
                      label: 'LIGHTS',
                      color: const Color(0xFFF0C766),
                      onTap: widget.onLightingTap,
                    ),
                    // HVAC (Side Unit)
                    _buildHotspot(
                      left: w * 0.17 + _tiltOffset.dx * 0.2,
                      top: h * 0.53 + _tiltOffset.dy * 0.2,
                      icon: Icons.ac_unit_rounded,
                      label: 'HVAC',
                      color: const Color(0xFF7CBEE0),
                      onTap: widget.onTerraceTap,
                    ),
                    // Garage
                    _buildHotspot(
                      left: w * 0.28 + _tiltOffset.dx * 0.2,
                      top: h * 0.70 + _tiltOffset.dy * 0.2,
                      icon: Icons.garage_rounded,
                      label: 'GARAGE',
                      color: const Color(0xFF9EA1A8),
                      onTap: widget.onGarageTap,
                    ),
                    // Battery Wall
                    _buildHotspot(
                      left: w * 0.68 + _tiltOffset.dx * 0.25,
                      top: h * 0.56 + _tiltOffset.dy * 0.25,
                      icon: Icons.battery_charging_full_rounded,
                      label: '${widget.batteryPercent}% BATT',
                      color: const Color(0xFF6BC596),
                      onTap: widget.onBatteryTap,
                    ),
                  ],
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildHotspot({
    required double left,
    required double top,
    required IconData icon,
    required String label,
    required Color color,
    VoidCallback? onTap,
  }) {
    final pulse = (math.sin(_pulseController.value * 2 * math.pi) + 1) / 2;
    return Positioned(
      left: left - 28,
      top: top - 16,
      child: GestureDetector(
        onTap: () {
          SoundService.playHotspotTap();
          onTap?.call();
        },
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 30 + pulse * 10,
                  height: 30 + pulse * 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: color.withValues(alpha: 0.45 - pulse * 0.35),
                      width: 1.5,
                    ),
                  ),
                ),
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF2A2E34),
                    border: Border.all(color: color, width: 1.4),
                    boxShadow: AppTheme.neuRaisedSm,
                  ),
                  child: Icon(icon, size: 13, color: color),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFF2A2E34),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: color.withValues(alpha: 0.4),
                  width: 0.8,
                ),
                boxShadow: AppTheme.neuRaisedSm,
              ),
              child: Text(
                label,
                style: GoogleFonts.nunito(
                  fontSize: 8.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EnergyPlatformPainter extends CustomPainter {
  final double progress;
  final Offset tilt;

  const _EnergyPlatformPainter({
    required this.progress,
    required this.tilt,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width * 0.5 + tilt.dx * 0.2;
    final cy = size.height * 0.56 + tilt.dy * 0.15;
    final unit = math.min(size.width, size.height) * 0.28;

    final platformRect = Rect.fromCenter(
      center: Offset(cx, cy + unit * 0.72),
      width: unit * 2.65,
      height: unit * 0.95,
    );
    canvas.drawOval(
      platformRect,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF6CCBAE).withValues(alpha: 0.22),
            const Color(0xFF6E9EEB).withValues(alpha: 0.08),
            Colors.transparent,
          ],
        ).createShader(platformRect),
    );

    canvas.drawOval(
      platformRect.deflate(unit * 0.14),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = const Color(0xFF6CCBAE).withValues(alpha: 0.42),
    );

    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF6CCBAE).withValues(alpha: 0.85);
    final startAngle = progress * 2 * math.pi;
    canvas.drawArc(
      platformRect.deflate(unit * 0.14),
      startAngle,
      math.pi * 0.45,
      false,
      arcPaint,
    );
    canvas.drawArc(
      platformRect.deflate(unit * 0.14),
      startAngle + math.pi,
      math.pi * 0.45,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(_EnergyPlatformPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.tilt != tilt;
}

class _EnergyFlowPainter extends CustomPainter {
  final double progress;
  final double flowSpeed;
  final Offset tilt;
  final bool isPowered;

  const _EnergyFlowPainter({
    required this.progress,
    required this.flowSpeed,
    required this.tilt,
    required this.isPowered,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (!isPowered) return;
    final w = size.width;
    final h = size.height;

    final solarPt = Offset(w * 0.46 + tilt.dx * 0.25, h * 0.22 + tilt.dy * 0.2);
    final battPt = Offset(w * 0.68 + tilt.dx * 0.25, h * 0.56 + tilt.dy * 0.2);
    final housePt = Offset(w * 0.38 + tilt.dx * 0.25, h * 0.46 + tilt.dy * 0.2);

    _drawFlowStream(
      canvas,
      solarPt,
      battPt,
      const Color(0xFF6CCBAE),
      (progress * flowSpeed) % 1.0,
    );
    _drawFlowStream(
      canvas,
      battPt,
      housePt,
      const Color(0xFF7CBEE0),
      ((progress * flowSpeed) + 0.45) % 1.0,
    );
  }

  void _drawFlowStream(
    Canvas canvas,
    Offset start,
    Offset end,
    Color color,
    double t,
  ) {
    canvas.drawLine(
      start,
      end,
      Paint()
        ..color = color.withValues(alpha: 0.28)
        ..strokeWidth = 1.6
        ..style = PaintingStyle.stroke,
    );

    final dotPos = Offset.lerp(start, end, t)!;
    canvas.drawCircle(
      dotPos,
      4.5,
      Paint()
        ..color = color.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawCircle(dotPos, 2.4, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_EnergyFlowPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.tilt != tilt ||
      oldDelegate.flowSpeed != flowSpeed;
}

class _Isometric3DHousePainter extends CustomPainter {
  final double progress;
  final double flowSpeed;
  final Offset tilt;
  final bool isPowered;

  const _Isometric3DHousePainter({
    required this.progress,
    required this.flowSpeed,
    required this.tilt,
    required this.isPowered,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width * 0.5 + tilt.dx * 0.25;
    final cy = size.height * 0.56 + tilt.dy * 0.2;
    final unit = math.min(size.width, size.height) * 0.28;

    // 1. Glowing Circular Energy Platform + Rotating Ring
    final platformRect = Rect.fromCenter(
      center: Offset(cx, cy + unit * 0.72),
      width: unit * 2.55,
      height: unit * 0.92,
    );
    canvas.drawOval(
      platformRect,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF6CCBAE).withValues(alpha: 0.22),
            const Color(0xFF6E9EEB).withValues(alpha: 0.08),
            Colors.transparent,
          ],
        ).createShader(platformRect),
    );

    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = const Color(0xFF6CCBAE).withValues(alpha: 0.45);
    canvas.drawOval(platformRect.deflate(unit * 0.14), ringPaint);

    // Rotating dashed energy arc on platform
    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF6CCBAE).withValues(alpha: 0.85);
    final startAngle = progress * 2 * math.pi;
    canvas.drawArc(
      platformRect.deflate(unit * 0.14),
      startAngle,
      math.pi * 0.45,
      false,
      arcPaint,
    );
    canvas.drawArc(
      platformRect.deflate(unit * 0.14),
      startAngle + math.pi,
      math.pi * 0.45,
      false,
      arcPaint,
    );

    // 2. Isometric House Geometry
    final baseFront = Offset(cx, cy + unit * 0.65);
    final baseLeft = Offset(cx - unit * 0.95, cy + unit * 0.22);
    final baseRight = Offset(cx + unit * 0.95, cy + unit * 0.22);
    final baseBack = Offset(cx, cy - unit * 0.2);

    final wallH = unit * 0.72;
    final topFront = baseFront.translate(0, -wallH);
    final topLeft = baseLeft.translate(0, -wallH);
    final topRight = baseRight.translate(0, -wallH);
    final topBack = baseBack.translate(0, -wallH);

    // Left Wall (Shadowed)
    final leftWall = Path()
      ..moveTo(baseLeft.dx, baseLeft.dy)
      ..lineTo(baseFront.dx, baseFront.dy)
      ..lineTo(topFront.dx, topFront.dy)
      ..lineTo(topLeft.dx, topLeft.dy)
      ..close();
    canvas.drawPath(
      leftWall,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF33383F), Color(0xFF2A2E34)],
        ).createShader(leftWall.getBounds()),
    );

    // Right Wall (Lit)
    final rightWall = Path()
      ..moveTo(baseFront.dx, baseFront.dy)
      ..lineTo(baseRight.dx, baseRight.dy)
      ..lineTo(topRight.dx, topRight.dy)
      ..lineTo(topFront.dx, topFront.dy)
      ..close();
    canvas.drawPath(
      rightWall,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF3E434B), Color(0xFF2A2E34)],
        ).createShader(rightWall.getBounds()),
    );

    // Glowing Living Room Window on Left Wall
    final winLeft = Path()
      ..moveTo(cx - unit * 0.62, cy + unit * 0.14)
      ..lineTo(cx - unit * 0.26, cy + unit * 0.30)
      ..lineTo(cx - unit * 0.26, cy + unit * 0.02)
      ..lineTo(cx - unit * 0.62, cy - unit * 0.14)
      ..close();
    canvas.drawPath(
      winLeft,
      Paint()..color = const Color(0xFFF0C766).withValues(alpha: 0.75),
    );

    // Battery Wall Unit on Right Wall
    final battRect = Path()
      ..moveTo(cx + unit * 0.55, cy + unit * 0.15)
      ..lineTo(cx + unit * 0.75, cy + unit * 0.05)
      ..lineTo(cx + unit * 0.75, cy - unit * 0.22)
      ..lineTo(cx + unit * 0.55, cy - unit * 0.12)
      ..close();
    canvas.drawPath(
      battRect,
      Paint()..color = const Color(0xFF6BC596).withValues(alpha: 0.85),
    );

    // 3. Pitched Roof
    final roofPeakFront = topFront.translate(-unit * 0.1, -unit * 0.48);
    final roofPeakBack = topBack.translate(-unit * 0.1, -unit * 0.48);

    // Roof Left Slope
    final roofLeft = Path()
      ..moveTo(topLeft.dx, topLeft.dy)
      ..lineTo(topFront.dx, topFront.dy)
      ..lineTo(roofPeakFront.dx, roofPeakFront.dy)
      ..lineTo(roofPeakBack.dx, roofPeakBack.dy)
      ..close();
    canvas.drawPath(
      roofLeft,
      Paint()..color = const Color(0xFF33383F),
    );

    // Roof Right Slope (with Solar Panels)
    final roofRight = Path()
      ..moveTo(topFront.dx, topFront.dy)
      ..lineTo(topRight.dx, topRight.dy)
      ..lineTo(topBack.dx, topBack.dy)
      ..lineTo(roofPeakBack.dx, roofPeakBack.dy)
      ..lineTo(roofPeakFront.dx, roofPeakFront.dy)
      ..close();
    canvas.drawPath(
      roofRight,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF33383F), Color(0xFF2A2E34)],
        ).createShader(roofRight.getBounds()),
    );

    // Solar Panel Grid on Roof
    final solarPaint = Paint()
      ..color = const Color(0xFF6CCBAE).withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawPath(roofRight, solarPaint);

    // Crisp neon edge highlights on house
    final edgePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawPath(leftWall, edgePaint);
    canvas.drawPath(rightWall, edgePaint);

    // 4. Animated Energy Flow Particles: Solar -> Battery -> House
    if (isPowered) {
      final solarPt = Offset(cx + unit * 0.18, cy - unit * 0.72);
      final battPt = Offset(cx + unit * 0.65, cy - unit * 0.04);
      final housePt = Offset(cx - unit * 0.25, cy + unit * 0.15);

      _drawFlowStream(
        canvas,
        solarPt,
        battPt,
        const Color(0xFF6CCBAE),
        (progress * flowSpeed) % 1.0,
      );
      _drawFlowStream(
        canvas,
        battPt,
        housePt,
        const Color(0xFF7CBEE0),
        ((progress * flowSpeed) + 0.45) % 1.0,
      );
    }
  }

  void _drawFlowStream(
    Canvas canvas,
    Offset start,
    Offset end,
    Color color,
    double t,
  ) {
    final linePaint = Paint()
      ..color = color.withValues(alpha: 0.32)
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    canvas.drawLine(start, end, linePaint);

    final dotPos = Offset.lerp(start, end, t)!;
    canvas.drawCircle(
      dotPos,
      4.5,
      Paint()
        ..color = color.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawCircle(
      dotPos,
      2.4,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(_Isometric3DHousePainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.tilt != tilt ||
      oldDelegate.flowSpeed != flowSpeed;
}
