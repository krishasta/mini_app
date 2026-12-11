import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/power_analyzer_provider.dart';

class DeckGalleryScreen extends StatelessWidget {
  const DeckGalleryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PowerAnalyzerProvider>();
    final isDark = provider.isDarkMode;

    final bgColor = isDark ? const Color(0xFF2A2E34) : const Color(0xFFECEEF2);
    final cardBg = isDark ? const Color(0xFF2A2E34) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF33383F) : const Color(0xFFEDEDED);
    final textMain = isDark ? Colors.white : const Color(0xFF2A2E34);
    final textMuted = isDark ? const Color(0xFF9EA1A8) : const Color(0xFF707277);

    final decks = [
      {
        'mode': DeckMode.bento,
        'title': 'Bento grid',
        'subtitle': 'Themes, anomaly flag, sparklines — current favorite',
        'icon': Icons.grid_view_rounded,
        'iconColor': const Color(0xFF6CCBAE),
      },
      {
        'mode': DeckMode.treemap,
        'title': 'Treemap',
        'subtitle': 'Fits 10+ devices, no scroll, tap to inspect',
        'icon': Icons.dashboard_customize_outlined,
        'iconColor': const Color(0xFFF0C766),
      },
      {
        'mode': DeckMode.bubbles,
        'title': 'Physics bubbles',
        'subtitle': 'Drag one, real collision physics push the rest',
        'icon': Icons.bubble_chart_outlined,
        'iconColor': const Color(0xFF9A9FEA),
      },
      {
        'mode': DeckMode.physicsCards,
        'title': 'Physics cards',
        'subtitle': 'Same engine, rectangular boxes instead of circles',
        'icon': Icons.layers_outlined,
        'iconColor': const Color(0xFF7CBEE0),
      },
      {
        'mode': DeckMode.twoByTwo,
        'title': '2×2 card grid',
        'subtitle': 'Simple dark cards — the earliest version',
        'icon': Icons.view_compact_rounded,
        'iconColor': const Color(0xFF6BC596),
      },
      {
        'mode': DeckMode.rankedList,
        'title': 'Ranked by draw / Trend',
        'subtitle': 'Live 30-min power curve and ranked appliance list',
        'icon': Icons.show_chart_rounded,
        'iconColor': const Color(0xFFEC9A64),
      },
    ];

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
          'Deck gallery',
          style: GoogleFonts.nunito(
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
            Text(
              'Concepts explored for the appliance-consumption view — pick one to open',
              style: GoogleFonts.nunito(
                fontSize: 13,
                color: textMuted,
              ),
            ),
            const SizedBox(height: 18),

            ...decks.map((deck) {
              final mode = deck['mode'] as DeckMode;
              final isSelected = provider.deckMode == mode;

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected ? const Color(0xFF6CCBAE) : cardBorder,
                    width: isSelected ? 1.8 : 1.2,
                  ),
                  boxShadow: AppTheme.neuRaised,
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: (deck['iconColor'] as Color).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      deck['icon'] as IconData,
                      color: deck['iconColor'] as Color,
                      size: 22,
                    ),
                  ),
                  title: Text(
                    deck['title'] as String,
                    style: GoogleFonts.nunito(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: textMain,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      deck['subtitle'] as String,
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        color: textMuted,
                      ),
                    ),
                  ),
                  trailing: Icon(
                    isSelected ? Icons.check_circle : Icons.arrow_forward_ios,
                    color: isSelected ? const Color(0xFF6CCBAE) : textMuted,
                    size: 16,
                  ),
                  onTap: () {
                    provider.setDeckMode(mode);
                    Navigator.pop(context);
                  },
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
