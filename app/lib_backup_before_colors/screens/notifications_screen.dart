import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/power_analyzer_provider.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PowerAnalyzerProvider>();
    final isDark = provider.isDarkMode;
    final notifications = provider.notifications;

    final todayItems = notifications.where((n) => n.section == 'TODAY').toList();
    final earlierItems = notifications.where((n) => n.section == 'EARLIER').toList();

    final bgColor = isDark ? const Color(0xFF2A2E34) : const Color(0xFFECEEF2);
    final cardBg = isDark ? const Color(0xFF2A2E34) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF33383F) : const Color(0xFFEDEDED);
    final textMain = isDark ? Colors.white : const Color(0xFF2A2E34);
    final textMuted = isDark ? const Color(0xFF9EA1A8) : const Color(0xFF707277);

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
          'Notifications',
          style: GoogleFonts.nunito(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: textMain,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          children: [
            if (todayItems.isNotEmpty) ...[
              _buildSectionHeader('TODAY', textMuted),
              const SizedBox(height: 10),
              ...todayItems.map((item) => _buildNotificationCard(item, cardBg, cardBorder, textMain, textMuted)),
              const SizedBox(height: 20),
            ],
            if (earlierItems.isNotEmpty) ...[
              _buildSectionHeader('EARLIER', textMuted),
              const SizedBox(height: 10),
              ...earlierItems.map((item) => _buildNotificationCard(item, cardBg, cardBorder, textMain, textMuted)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, Color textMuted) {
    return Text(
      title,
      style: GoogleFonts.nunito(
        fontSize: 10.5,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.0,
        color: textMuted,
      ),
    );
  }

  Widget _buildNotificationCard(
    HomeEnergyNotificationItem item,
    Color cardBg,
    Color cardBorder,
    Color textMain,
    Color textMuted,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.neuRaised,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: item.iconColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(item.icon, color: item.iconColor, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: GoogleFonts.nunito(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: textMain,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.description,
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    height: 1.4,
                    color: textMuted,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  item.timeAgo,
                  style: GoogleFonts.nunito(
                    fontSize: 10.5,
                    color: textMuted.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
