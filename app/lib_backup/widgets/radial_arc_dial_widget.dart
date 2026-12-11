import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// The futuristic curved radial arc dial widget from the GrindSync design
class RadialArcDialWidget extends StatelessWidget {
  final VoidCallback onOverviewTap;
  final VoidCallback onActionsTap;
  final VoidCallback onAlertsTap;
  final VoidCallback onCenterFabTap;

  const RadialArcDialWidget({
    super.key,
    required this.onOverviewTap,
    required this.onActionsTap,
    required this.onAlertsTap,
    required this.onCenterFabTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 200,
      child: Stack(
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.none,
        children: [
          // 1. Curved dark teal arc background
          CustomPaint(
            size: const Size(double.infinity, 200),
            painter: _CurvedArcDialPainter(),
          ),

          // 2. Center glowing ambient aura
          Positioned(
            bottom: 12,
            child: Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF00E5B0).withValues(alpha: 0.45),
                    blurRadius: 36,
                    spreadRadius: 8,
                  ),
                ],
              ),
            ),
          ),

          // 3. Three radial action buttons (OVERVIEW, ACTIONS, ALERTS)
          Positioned(
            left: 28,
            bottom: 84,
            child: _buildDialItem(
              label: 'OVERVIEW',
              icon: Icons.nightlight_round,
              onTap: onOverviewTap,
            ),
          ),
          Positioned(
            bottom: 114,
            child: _buildDialItem(
              label: 'ACTIONS',
              icon: Icons.grid_view_rounded,
              onTap: onActionsTap,
            ),
          ),
          Positioned(
            right: 28,
            bottom: 84,
            child: _buildDialItem(
              label: 'ALERTS',
              icon: Icons.warning_amber_rounded,
              onTap: onAlertsTap,
            ),
          ),

          // 4. Central Glowing Hexagonal / Faceted Button
          Positioned(
            bottom: 14,
            child: GestureDetector(
              onTap: onCenterFabTap,
              child: Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const RadialGradient(
                    colors: [
                      Color(0xFF26EAC0),
                      Color(0xFF00B88C),
                      Color(0xFF07242C),
                    ],
                    stops: [0.0, 0.65, 1.0],
                  ),
                  border: Border.all(
                    color: const Color(0xFF65F7D6),
                    width: 2.0,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF00E5B0).withValues(alpha: 0.6),
                      blurRadius: 20,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Center(
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF0B1920),
                      border: Border.all(
                        color: const Color(0xFF00E5B0).withValues(alpha: 0.5),
                        width: 1.5,
                      ),
                    ),
                    child: const Icon(
                      Icons.auto_awesome,
                      color: Color(0xFF00E5B0),
                      size: 18,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDialItem({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Circular Text Label
          Text(
            label,
            style: GoogleFonts.inter(
              color: const Color(0xFF7E9DAA),
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 2.2,
            ),
          ),
          const SizedBox(height: 6),
          // Circular Glass Button
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF102129).withValues(alpha: 0.85),
              border: Border.all(
                color: const Color(0xFF223C47),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Icon(
              icon,
              color: const Color(0xFF90B5C2),
              size: 20,
            ),
          ),
        ],
      ),
    );
  }
}

class _CurvedArcDialPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Curved crescent arc path
    final path = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.45)
      ..quadraticBezierTo(w * 0.5, h * 0.05, w, h * 0.45)
      ..lineTo(w, h)
      ..close();

    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFF132731).withValues(alpha: 0.95),
          const Color(0xFF0A171D),
          const Color(0xFF070F13),
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawPath(path, paint);

    // Glowing rim stroke along top curve
    final rimPath = Path()
      ..moveTo(0, h * 0.45)
      ..quadraticBezierTo(w * 0.5, h * 0.05, w, h * 0.45);

    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..shader = LinearGradient(
        colors: [
          const Color(0xFF00E5B0).withValues(alpha: 0.1),
          const Color(0xFF00E5B0).withValues(alpha: 0.65),
          const Color(0xFF00E5B0).withValues(alpha: 0.1),
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawPath(rimPath, rimPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
