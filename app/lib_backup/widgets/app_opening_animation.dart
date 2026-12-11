import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppOpeningAnimationOverlay extends StatefulWidget {
  final Widget child;

  const AppOpeningAnimationOverlay({super.key, required this.child});

  @override
  State<AppOpeningAnimationOverlay> createState() => _AppOpeningAnimationOverlayState();
}

class _AppOpeningAnimationOverlayState extends State<AppOpeningAnimationOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _splashController;
  late final AnimationController _rotationController;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _contentFadeIn;
  bool _isAnimationComplete = false;

  @override
  void initState() {
    super.initState();

    // Continuous spin controller for the round rotating logo
    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();

    // Splash transition controller
    _splashController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );

    _fadeAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _splashController,
        curve: const Interval(0.78, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(
        parent: _splashController,
        curve: const Interval(0.78, 1.0, curve: Curves.easeInQuad),
      ),
    );

    _contentFadeIn = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _splashController,
        curve: const Interval(0.7, 1.0, curve: Curves.easeOut),
      ),
    );

    _splashController.forward().then((_) {
      if (mounted) {
        setState(() {
          _isAnimationComplete = true;
        });
      }
    });
  }

  @override
  void dispose() {
    _rotationController.dispose();
    _splashController.dispose();
    super.dispose();
  }

  void _skipAnimation() {
    _splashController.stop();
    setState(() {
      _isAnimationComplete = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isAnimationComplete) {
      return widget.child;
    }

    return Stack(
      children: [
        // Main Dashboard in the background
        AnimatedBuilder(
          animation: _contentFadeIn,
          builder: (context, child) {
            return Opacity(
              opacity: _contentFadeIn.value,
              child: child,
            );
          },
          child: widget.child,
        ),

        // Faceted Emerald Gem Loading Overlay
        AnimatedBuilder(
          animation: _splashController,
          builder: (context, _) {
            return Opacity(
              opacity: _fadeAnimation.value,
              child: Transform.scale(
                scale: _scaleAnimation.value,
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment.center,
                      radius: 1.1,
                      colors: [
                        Color(0xFF0F1B2E),
                        Color(0xFF0B111E),
                        Color(0xFF060910),
                      ],
                    ),
                  ),
                  child: SafeArea(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Rotating Round Faceted Gem Logo
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              // Outer Glowing Aura Ring
                              Container(
                                width: 160,
                                height: 160,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFF1B9A68).withValues(alpha: 0.35),
                                      blurRadius: 40,
                                      spreadRadius: 8,
                                    ),
                                  ],
                                ),
                              ),

                              // Rotating Gem
                              RotationTransition(
                                turns: _rotationController,
                                child: Container(
                                  width: 140,
                                  height: 140,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF0B1A2C),
                                    borderRadius: BorderRadius.circular(32),
                                    border: Border.all(
                                      color: const Color(0xFF1B9A68).withValues(alpha: 0.4),
                                      width: 1.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.6),
                                        blurRadius: 16,
                                        offset: const Offset(0, 8),
                                      ),
                                    ],
                                  ),
                                  child: const CustomPaint(
                                    painter: FacetedGemLogoPainter(),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 36),

                          // App Title
                          Text(
                            "MINNIE",
                            style: GoogleFonts.outfit(
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 3.0,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            "Real-Time MQTT Power & Waveform Stream",
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              color: const Color(0xFF94A3B8),
                            ),
                          ),
                          const SizedBox(height: 28),

                          // Loading Bar
                          SizedBox(
                            width: 180,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: _splashController.value < 0.75
                                    ? (_splashController.value / 0.75)
                                    : 1.0,
                                minHeight: 4,
                                backgroundColor: const Color(0xFF1E2D48),
                                valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF1B9A68)),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Status Text
                          Text(
                            _splashController.value < 0.4
                                ? "INITIALIZING SENSORS..."
                                : (_splashController.value < 0.75
                                    ? "CONNECTING TO 98.130.58.226:1883..."
                                    : "LIVE TELEMETRY READY"),
                            style: GoogleFonts.robotoMono(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.8,
                              color: const Color(0xFF38E1B0),
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Tap to skip
                          GestureDetector(
                            onTap: _skipAnimation,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.15),
                                ),
                              ),
                              child: Text(
                                "TAP TO SKIP",
                                style: GoogleFonts.robotoMono(
                                  fontSize: 10,
                                  color: const Color(0xFF94A3B8),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

/// Custom Painter that accurately draws the Faceted Emerald Gem Logo from the reference image
class FacetedGemLogoPainter extends CustomPainter {
  final Color? lineColor;
  final Color? centerColor;
  final double strokeWidth;

  const FacetedGemLogoPainter({
    this.lineColor,
    this.centerColor,
    this.strokeWidth = 3.8,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = size.width * 0.42;
    final innerRadius = size.width * 0.22;

    final primaryLineColor = lineColor ?? Colors.white;
    final primaryCenterColor = centerColor ?? const Color(0xFF1B9A68);

    final linePaint = Paint()
      ..color = primaryLineColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final emeraldFillPaint = Paint()
      ..color = primaryCenterColor // Emerald Green Center
      ..style = PaintingStyle.fill;

    // 1. Draw Center Solid Emerald Hexagon
    final innerPath = Path();
    const int innerPoints = 6;
    final List<Offset> innerVertices = [];
    for (int i = 0; i < innerPoints; i++) {
      final angle = (i * 2 * math.pi / innerPoints) - (math.pi / 2);
      final pt = Offset(
        center.dx + innerRadius * math.cos(angle),
        center.dy + innerRadius * math.sin(angle),
      );
      innerVertices.add(pt);
      if (i == 0) {
        innerPath.moveTo(pt.dx, pt.dy);
      } else {
        innerPath.lineTo(pt.dx, pt.dy);
      }
    }
    innerPath.close();

    // Fill emerald green center
    canvas.drawPath(innerPath, emeraldFillPaint);
    // Draw outline of center
    canvas.drawPath(innerPath, linePaint);

    // 2. Generate 12 Outer Dodecagon Vertices
    const int outerPoints = 12;
    final List<Offset> outerVertices = [];
    final outerPath = Path();
    for (int i = 0; i < outerPoints; i++) {
      final angle = (i * 2 * math.pi / outerPoints) - (math.pi / 2);
      final pt = Offset(
        center.dx + outerRadius * math.cos(angle),
        center.dy + outerRadius * math.sin(angle),
      );
      outerVertices.add(pt);
      if (i == 0) {
        outerPath.moveTo(pt.dx, pt.dy);
      } else {
        outerPath.lineTo(pt.dx, pt.dy);
      }
    }
    outerPath.close();

    // Draw 12-sided outer ring
    canvas.drawPath(outerPath, linePaint);

    // 3. Draw Facet Lines connecting Inner Hexagon to Outer Dodecagon
    // Inner vertex i connects to outer vertex 2*i
    for (int i = 0; i < innerPoints; i++) {
      final innerPt = innerVertices[i];
      final outerPtPrimary = outerVertices[(i * 2) % outerPoints];
      final outerPtPrev = outerVertices[(i * 2 - 1 + outerPoints) % outerPoints];
      final outerPtNext = outerVertices[(i * 2 + 1) % outerPoints];

      // Radial strut to main vertex
      canvas.drawLine(innerPt, outerPtPrimary, linePaint);

      // Diagonal facet struts forming triangles and quadrilaterals
      canvas.drawLine(innerPt, outerPtPrev, linePaint);
      canvas.drawLine(innerPt, outerPtNext, linePaint);
    }
  }

  @override
  bool shouldRepaint(covariant FacetedGemLogoPainter oldDelegate) {
    return oldDelegate.lineColor != lineColor ||
        oldDelegate.centerColor != centerColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
