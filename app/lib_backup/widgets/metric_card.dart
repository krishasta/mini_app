import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/power_analyzer_provider.dart';
import '../theme/app_theme.dart';

class MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final Color? valueColor;

  const MetricCard({
    super.key,
    required this.label,
    required this.value,
    this.unit = "",
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PowerAnalyzerProvider>();
    final isDark = provider.isDarkMode;
    final defaultTextColor = isDark ? Colors.white : AppTheme.lightTextMain;
    final effectiveColor = valueColor ?? defaultTextColor;

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.getCardBg(isDark),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppTheme.getBorder(isDark), width: 0.8),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: const Color(0xFF0F172A).withAlpha(8),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Label
          Flexible(
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: AppTheme.getTextMuted(isDark),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 2),

          // Value (Bold & Colored)
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: GoogleFonts.robotoMono(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: effectiveColor,
                ),
              ),
            ),
          ),

          // Unit
          if (unit.isNotEmpty) ...[
            const SizedBox(height: 1),
            Flexible(
              child: Text(
                unit,
                style: GoogleFonts.inter(
                  fontSize: 10,
                  color: AppTheme.getTextMuted(isDark),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ] else
            const SizedBox(height: 12),
        ],
      ),
    );
  }
}
