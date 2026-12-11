import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/power_analyzer_provider.dart';

class WorldVsMeScreen extends StatelessWidget {
  const WorldVsMeScreen({super.key});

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
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: textMain, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'World vs. Me',
          style: GoogleFonts.nunito(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: textMain,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          children: [
            const SizedBox(height: 10),
            Center(
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF1FBF95).withValues(alpha: 0.15),
                ),
                child: const Center(
                  child: Icon(Icons.people_outline, color: Color(0xFF2DE2B0), size: 30),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'The whisper network is still warming up',
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: textMain,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'We compare you to nearby homes by quietly averaging anonymous usage — no addresses, no names, just vibes and voltage. Not enough devices are reporting nearby yet for that to mean anything.',
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(
                fontSize: 14,
                height: 1.5,
                color: textMuted,
              ),
            ),
            const SizedBox(height: 28),

            // Devices reporting progress
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
                boxShadow: AppTheme.neuRaised,
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Devices reporting nearby',
                        style: GoogleFonts.nunito(fontSize: 14, color: textMuted),
                      ),
                      Text(
                        '${provider.whisperNearbyCount} of ~8 needed',
                        style: GoogleFonts.nunito(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF2DE2B0),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: provider.whisperNearbyCount / 8.0,
                      minHeight: 6,
                      backgroundColor: isDark ? const Color(0xFF252A3D) : const Color(0xFFEDEDED),
                      valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF2DE2B0)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Join the whisper network switch card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
                boxShadow: AppTheme.neuRaised,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Join the whisper network',
                          style: GoogleFonts.nunito(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: textMain,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Share your usage anonymously so neighbors (and you) can see how homes like yours actually behave.',
                          style: GoogleFonts.nunito(
                            fontSize: 12,
                            height: 1.4,
                            color: textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Switch(
                    value: provider.whisperOptIn,
                    activeTrackColor: const Color(0xFF2DE2B0),
                    onChanged: provider.toggleWhisperOptIn,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            Text(
              'WHY IT TAKES A WHILE',
              style: GoogleFonts.nunito(
                fontSize: 10.5,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
                color: textMuted,
              ),
            ),
            const SizedBox(height: 12),

            _buildWhyItem(
              Icons.check_box_outline_blank,
              'A handful of nearby homes need the same setup running before an average means anything.',
              textMuted,
            ),
            const SizedBox(height: 10),
            _buildWhyItem(
              Icons.radio_button_unchecked,
              'It\'s entirely your call — comparisons only switch on for homes that opt in above.',
              textMuted,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWhyItem(IconData icon, String text, Color textMuted) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: textMuted, size: 16),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.nunito(
              fontSize: 12,
              height: 1.45,
              color: textMuted,
            ),
          ),
        ),
      ],
    );
  }
}
