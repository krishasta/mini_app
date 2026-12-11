import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/device_load_breakdown.dart';
import '../providers/power_analyzer_provider.dart';
import '../theme/app_theme.dart';

class DeviceLoadBreakdownPanel extends StatefulWidget {
  const DeviceLoadBreakdownPanel({super.key});

  @override
  State<DeviceLoadBreakdownPanel> createState() => _DeviceLoadBreakdownPanelState();
}

class _DeviceLoadBreakdownPanelState extends State<DeviceLoadBreakdownPanel> {
  final DeviceLoadBreakdownEstimator _estimator = DeviceLoadBreakdownEstimator();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PowerAnalyzerProvider>();
    final isDark = provider.isDarkMode;
    final realPower = provider.latest.realPowerR;
    final breakdown = _estimator.estimateBreakdown(realPower);
    final width = MediaQuery.of(context).size.width;

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.getCardBg(isDark),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.getBorder(isDark), width: 0.8),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: const Color(0xFF0F172A).withAlpha(8),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Section Title
          Text(
            "LOAD DISTRIBUTION BY DEVICE TYPE",
            style: GoogleFonts.inter(
              fontSize: 13.5,
              fontWeight: FontWeight.bold,
              color: AppTheme.getTextMuted(isDark),
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 12),

          // Cards Row / Grid
          if (width >= 900)
            Row(
              children: breakdown.map((item) {
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: _buildDeviceCard(item, isDark),
                  ),
                );
              }).toList(),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: width >= 600 ? 4 : 2,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                mainAxisExtent: 110,
              ),
              itemCount: breakdown.length,
              itemBuilder: (context, idx) => _buildDeviceCard(breakdown[idx], isDark),
            ),
        ],
      ),
    );
  }

  Widget _buildDeviceCard(DeviceLoadItem item, bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCardInnerBg : const Color(0xFFF0F7FF),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isDark ? AppTheme.darkBorder.withAlpha(120) : const Color(0xFFCFE2FE),
          width: 0.8,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // 1. Icon + Category Label
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                item.category.icon,
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  item.category.label,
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
            ],
          ),
          const SizedBox(height: 4),

          // 2. Value in Watts (Bold & Category Colored)
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                item.watts > 0 ? item.watts.toStringAsFixed(0) : "--",
                style: GoogleFonts.robotoMono(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: item.category.color,
                ),
              ),
            ),
          ),
          const SizedBox(height: 1),

          // 3. Unit "W"
          Text(
            "W",
            style: GoogleFonts.inter(
              fontSize: 10,
              color: AppTheme.getTextMuted(isDark),
            ),
          ),
          const SizedBox(height: 3),

          // 4. Percentage "%"
          Text(
            item.percentage > 0 ? "${item.percentage.toStringAsFixed(0)}%" : "--%",
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: AppTheme.getTextMuted(isDark),
            ),
          ),
        ],
      ),
    );
  }
}
