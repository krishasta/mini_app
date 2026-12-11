import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/power_analyzer_provider.dart';

class TipsMaintenanceScreen extends StatelessWidget {
  const TipsMaintenanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PowerAnalyzerProvider>();
    final isDark = provider.isDarkMode;

    final bgColor = isDark ? const Color(0xFF0B111E) : const Color(0xFFF8FAFC);
    final cardBg = isDark ? const Color(0xFF131D30) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF1E2D48) : const Color(0xFFE2E8F0);
    final textMain = isDark ? Colors.white : const Color(0xFF0F172A);
    final textMuted = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: textMain, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Tips & maintenance',
          style: GoogleFonts.inter(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: textMain,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          children: [
            // Section 1: Due for Maintenance
            Text(
              'DUE FOR MAINTENANCE',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
                color: textMuted,
              ),
            ),
            const SizedBox(height: 12),

            ...provider.maintenanceTasks.map((task) {
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: cardBorder, width: 1.2),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.add, color: Color(0xFFF59E0B), size: 18),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            task.title,
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: textMain,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            task.subtitle,
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: task.isDone ? const Color(0xFF38E1B0) : textMain,
                        side: BorderSide(
                          color: task.isDone ? const Color(0xFF38E1B0) : cardBorder,
                        ),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      onPressed: () => provider.toggleMaintenanceDone(task.id),
                      child: Text(
                        task.isDone ? 'Done ✓' : 'Mark done',
                        style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              );
            }),

            const SizedBox(height: 24),

            // Section 2: Efficiency Tips
            Text(
              'EFFICIENCY TIPS',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
                color: textMuted,
              ),
            ),
            const SizedBox(height: 12),

            _buildTipCard(
              icon: Icons.ac_unit,
              iconColor: const Color(0xFF00E5BE),
              title: 'Air Conditioner',
              tip: 'Set to 24–26°C instead of 18°C — every degree lower can add ~6% to its power draw. Clean or replace the filter monthly during heavy use.',
              cardBg: cardBg,
              cardBorder: cardBorder,
              textMain: textMain,
              textMuted: textMuted,
            ),
            _buildTipCard(
              icon: Icons.water_drop_outlined,
              iconColor: const Color(0xFFFF8A3D),
              title: 'Water Heater',
              tip: 'Insulate the tank and pipes to cut standby heat loss. In hard-water areas, descale yearly — scale buildup makes it work harder for the same hot water.',
              cardBg: cardBg,
              cardBorder: cardBorder,
              textMain: textMain,
              textMuted: textMuted,
            ),
            _buildTipCard(
              icon: Icons.kitchen_outlined,
              iconColor: const Color(0xFF38BDF8),
              title: 'Refrigerator',
              tip: 'Keep coils dust-free (vacuum twice a year), don\'t overpack the shelves, and check the door seal — a weak seal quietly doubles its workload.',
              cardBg: cardBg,
              cardBorder: cardBorder,
              textMain: textMain,
              textMuted: textMuted,
            ),
            _buildTipCard(
              icon: Icons.album_outlined,
              iconColor: const Color(0xFF22C55E),
              title: 'Washing Machine',
              tip: 'Wash full loads where possible, use cold/warm cycles over hot, and clean the lint filter and drum monthly to keep it running efficiently.',
              cardBg: cardBg,
              cardBorder: cardBorder,
              textMain: textMain,
              textMuted: textMuted,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTipCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String tip,
    required Color cardBg,
    required Color cardBorder,
    required Color textMain,
    required Color textMuted,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cardBorder, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: iconColor, size: 18),
              const SizedBox(width: 8),
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: textMain,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            tip,
            style: GoogleFonts.inter(
              fontSize: 12,
              height: 1.45,
              color: textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
