import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../theme/app_theme.dart';
import '../../widgets/deck_views.dart' show getApplianceIcon;

/// Shared building blocks for the Sense-style screens.
class SenseColors {
  static Color bg(bool isDark) => isDark ? AppTheme.neuBase : AppTheme.neuBaseLight;
  static Color text(bool isDark) => AppTheme.getTextMain(isDark);
  static Color muted(bool isDark) => AppTheme.getTextMuted(isDark);
  static Color dim(bool isDark) => AppTheme.getTextDim(isDark);
  static const Color accent = AppTheme.brandTeal;
  static const Color alwaysOn = Color(0xFF8A93A6);
  static const Color other = Color(0xFF5C6478);
}

String formatWatts(double w) {
  if (w >= 10000) return '${(w / 1000).toStringAsFixed(1)} kW';
  return '${NumberFormat.decimalPattern().format(w.round())} W';
}

String formatTime(DateTime t) => DateFormat('h:mm a').format(t);

String timeAgo(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inSeconds < 60) return 'Just now';
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  if (d.inHours < 24) return '${d.inHours} h ago';
  return DateFormat('d MMM').format(t);
}

IconData deviceIcon(String iconName) => getApplianceIcon(iconName);

TextStyle senseText(
  double size, {
  FontWeight weight = FontWeight.w500,
  Color? color,
  double? spacing,
  double? height,
}) {
  return GoogleFonts.nunito(
    fontSize: size,
    fontWeight: weight,
    color: color,
    letterSpacing: spacing,
    height: height,
  );
}

/// Large screen title used at the top of every Sense-style tab.
class SenseTitle extends StatelessWidget {
  final String title;
  final bool isDark;
  final List<Widget> actions;

  const SenseTitle({
    super.key,
    required this.title,
    required this.isDark,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: senseText(28, weight: FontWeight.w800, color: SenseColors.text(isDark)),
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}

/// Round raised icon button for headers.
class SenseIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool isDark;
  final bool showDot;

  const SenseIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    required this.isDark,
    this.showDot = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: NeuPressable(
        onTap: onTap,
        child: Container(
          width: 42,
          height: 42,
          decoration: AppTheme.neuDecoration(isDark: isDark, borderRadius: 21, small: true),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(icon, size: 20, color: SenseColors.muted(isDark)),
              if (showDot)
                Positioned(
                  top: 10,
                  right: 11,
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: AppTheme.brandYellow,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Section label like "TIMELINE" / "ON NOW".
class SenseSectionLabel extends StatelessWidget {
  final String text;
  final bool isDark;
  final Widget? trailing;

  const SenseSectionLabel(this.text, {super.key, required this.isDark, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text.toUpperCase(),
              style: senseText(12, weight: FontWeight.w800, color: SenseColors.dim(isDark), spacing: 1.2),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Raised card with standard padding.
class SenseCard extends StatelessWidget {
  final Widget child;
  final bool isDark;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final VoidCallback? onTap;

  const SenseCard({
    super.key,
    required this.child,
    required this.isDark,
    this.padding = const EdgeInsets.all(18),
    this.margin = const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final card = Container(
      margin: margin,
      padding: padding,
      decoration: AppTheme.neuDecoration(isDark: isDark, borderRadius: 24),
      child: child,
    );
    if (onTap == null) return card;
    return NeuPressable(onTap: onTap, child: card);
  }
}

/// Coloured round icon used in lists and the timeline.
class DeviceIconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final bool active;
  final double size;

  const DeviceIconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.active = true,
    this.size = 44,
  });

  @override
  Widget build(BuildContext context) {
    final c = active ? color : SenseColors.other;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: c.withValues(alpha: 0.16),
      ),
      child: Icon(icon, size: size * 0.48, color: c),
    );
  }
}

/// Small "● LIVE" indicator.
class LiveDot extends StatefulWidget {
  final bool connected;
  const LiveDot({super.key, required this.connected});

  @override
  State<LiveDot> createState() => _LiveDotState();
}

class _LiveDotState extends State<LiveDot> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.connected ? AppTheme.brandGreen : AppTheme.brandRed;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        FadeTransition(
          opacity: Tween<double>(begin: 0.35, end: 1).animate(_c),
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          widget.connected ? 'LIVE' : 'OFFLINE',
          style: senseText(11, weight: FontWeight.w800, color: color, spacing: 1),
        ),
      ],
    );
  }
}

/// Simple area chart drawn with a CustomPainter (no chart package needed).
class PowerAreaChart extends StatelessWidget {
  final List<double> values;
  final Color color;
  final double height;
  final bool showGrid;

  const PowerAreaChart({
    super.key,
    required this.values,
    this.color = AppTheme.brandTeal,
    this.height = 200,
    this.showGrid = true,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _AreaPainter(values, color, showGrid,
            Theme.of(context).brightness == Brightness.dark),
      ),
    );
  }
}

class _AreaPainter extends CustomPainter {
  final List<double> values;
  final Color color;
  final bool showGrid;
  final bool isDark;

  _AreaPainter(this.values, this.color, this.showGrid, this.isDark);

  @override
  void paint(Canvas canvas, Size size) {
    if (showGrid) {
      final grid = Paint()
        ..color = (isDark ? Colors.white : Colors.black).withValues(alpha: 0.06)
        ..strokeWidth = 1;
      for (int i = 1; i < 4; i++) {
        final y = size.height * i / 4;
        canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
      }
    }
    if (values.length < 2) return;
    double maxV = values.reduce((a, b) => a > b ? a : b);
    if (maxV <= 0) maxV = 1;
    maxV *= 1.15;
    final dx = size.width / (values.length - 1);
    final line = Path();
    for (int i = 0; i < values.length; i++) {
      final x = i * dx;
      final y = size.height - (values[i] / maxV) * size.height;
      if (i == 0) {
        line.moveTo(x, y);
      } else {
        line.lineTo(x, y);
      }
    }
    final area = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.35), color.withValues(alpha: 0.0)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    final last = Offset(size.width, size.height - (values.last / maxV) * size.height);
    canvas.drawCircle(last, 5, Paint()..color = color.withValues(alpha: 0.3));
    canvas.drawCircle(last, 3, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _AreaPainter old) =>
      old.values != values || old.color != color || old.isDark != isDark;
}

/// Down-samples a list to at most [maxPoints] by averaging buckets.
List<double> downsample(List<double> src, int maxPoints) {
  if (src.length <= maxPoints) return src;
  final bucket = src.length / maxPoints;
  final out = <double>[];
  for (int i = 0; i < maxPoints; i++) {
    final start = (i * bucket).floor();
    final end = ((i + 1) * bucket).floor().clamp(start + 1, src.length);
    double sum = 0;
    for (int j = start; j < end; j++) {
      sum += src[j];
    }
    out.add(sum / (end - start));
  }
  return out;
}
