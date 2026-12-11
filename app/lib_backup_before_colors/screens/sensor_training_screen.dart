import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/power_analyzer_provider.dart';

class SensorTrainingScreen extends StatelessWidget {
  const SensorTrainingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PowerAnalyzerProvider>();
    final isDark = provider.isDarkMode;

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
          'Train your sensors',
          style: GoogleFonts.nunito(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: textMain,
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top Level & XP Card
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
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFF6CCBAE).withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(Icons.sync_alt, color: Color(0xFF6CCBAE), size: 18),
                            ),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'SENSOR SENSEI · LVL ${provider.sensorLevel}',
                                  style: GoogleFonts.nunito(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.8,
                                    color: textMuted,
                                  ),
                                ),
                                Text(
                                  '${provider.sensorXp} XP',
                                  style: GoogleFonts.nunito(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: textMain,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Text(
                          '${provider.sensorQuestionsLeft} left today',
                          style: GoogleFonts.nunito(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF6CCBAE),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: provider.sensorXp / 100.0,
                        minHeight: 6,
                        backgroundColor: isDark ? const Color(0xFF33383F) : const Color(0xFFEDEDED),
                        valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF6CCBAE)),
                      ),
                    ),
                  ],
                ),
              ),

              const Spacer(flex: 1),

              // Center Interactive Challenge Card (Page 4)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: AppTheme.neuRaised,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'WE SPOTTED SOMETHING',
                      style: GoogleFonts.nunito(
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                        color: textMuted,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF6CCBAE).withValues(alpha: 0.12),
                      ),
                      child: const Center(
                        child: Icon(Icons.water_drop_outlined, color: Color(0xFF6CCBAE), size: 30),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'A 0.6 kW burst at 2:14 PM',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.nunito(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: textMain,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'It\'s warm, it\'s sudden, it disappears after 20 minutes. Ring a bell?',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.nunito(
                        fontSize: 14,
                        height: 1.4,
                        color: textMuted,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Water Heater?',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.nunito(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: textMain,
                      ),
                    ),
                    const SizedBox(height: 28),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: textMain,
                              side: BorderSide(color: cardBorder, width: 1.2),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                            ),
                            onPressed: () {
                              provider.answerSensorTraining(false);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Feedback saved! +5 XP earned.')),
                              );
                            },
                            child: Text(
                              'Nope',
                              style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF6CCBAE),
                              foregroundColor: const Color(0xFF2A2E34),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                              elevation: 0,
                            ),
                            onPressed: () {
                              provider.answerSensorTraining(true);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Awesome! Water Heater confirmed. +15 XP! 🎉')),
                              );
                            },
                            child: Text(
                              'Yes, that\'s it!',
                              style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const Spacer(flex: 2),
            ],
          ),
        ),
      ),
    );
  }
}
