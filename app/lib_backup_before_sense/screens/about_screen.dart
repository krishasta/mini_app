import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/power_analyzer_provider.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PowerAnalyzerProvider>();
    final isDark = provider.isDarkMode;

    final bgColor = isDark ? const Color(0xFF1C2030) : const Color(0xFFECEEF2);
    final cardBg = isDark ? const Color(0xFF1C2030) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF252A3D) : const Color(0xFFEDEDED);
    final textMain = isDark ? Colors.white : const Color(0xFF1C2030);
    final textMuted = isDark ? const Color(0xFF9EA1A8) : const Color(0xFF707277);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        title: Text(
          'About',
          style: GoogleFonts.nunito(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: textMain,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          children: [
            const SizedBox(height: 10),
            // Top App Icon
            Container(
              width: 60,
              height: 60,
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF1FBF95).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(Icons.bolt, color: Color(0xFF2DE2B0), size: 28),
              ),
            ),
            const SizedBox(height: 16),

            // Title & Version
            Text(
              'Home Energy',
              style: GoogleFonts.nunito(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: textMain,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'v0.1 · internal prototype',
              style: GoogleFonts.nunito(
                fontSize: 14,
                color: textMuted,
              ),
            ),
            const SizedBox(height: 16),

            // Description Paragraph
            Text(
              'A concept app for visualizing disaggregated appliance-level power consumption. Built to explore different ways of presenting NILM output to end users — this build is for internal review, not a production release.',
              style: GoogleFonts.nunito(
                fontSize: 14,
                height: 1.5,
                color: textMuted,
              ),
            ),
            const SizedBox(height: 28),

            // Stat Cards Row
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: AppTheme.neuRaised,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'DECKS EXPLORED',
                          style: GoogleFonts.nunito(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.8,
                            color: textMuted,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '8',
                          style: GoogleFonts.nunito(
                            fontSize: 28,
                            fontWeight: FontWeight.w300,
                            color: textMain,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: AppTheme.neuRaised,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'DEVICES TRACKED',
                          style: GoogleFonts.nunito(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.8,
                            color: textMuted,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '11',
                          style: GoogleFonts.nunito(
                            fontSize: 28,
                            fontWeight: FontWeight.w300,
                            color: textMain,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),

            // Feedback Section
            Text(
              'FEEDBACK',
              style: GoogleFonts.nunito(
                fontSize: 10.5,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
                color: textMuted,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Share thoughts on the deck gallery with the product team before we pick a direction to build for real.',
              style: GoogleFonts.nunito(
                fontSize: 14,
                height: 1.45,
                color: textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
