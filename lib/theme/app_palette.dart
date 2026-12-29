import 'package:material_ui/material_ui.dart';

class AppPalette {
  const AppPalette({
    required this.isDark,
    required this.bg,
    required this.card,
    required this.cardSoft,
    required this.border,
    required this.pillBg,
    required this.navBg,
    required this.primary,
    required this.primaryBright,
    required this.text,
    required this.textMuted,
    required this.waveTop,
    required this.waveBottom,
    required this.warning,
    required this.danger,
  });

  final bool isDark;
  final Color bg;
  final Color card;
  final Color cardSoft;
  final Color border;
  final Color pillBg;
  final Color navBg;
  final Color primary;
  final Color primaryBright;
  final Color text;
  final Color textMuted;
  final Color waveTop;
  final Color waveBottom;
  final Color warning;
  final Color danger;

  static const dark = AppPalette(
    isDark: true,
    bg: Color(0xFF030A07),
    card: Color(0xFF0B1912),
    cardSoft: Color(0xFF10241A),
    border: Color(0xFF1C3A29),
    pillBg: Color(0xFF112A1C),
    navBg: Color(0xFF07130D),
    primary: Color(0xFF22C55E),
    primaryBright: Color(0xFF4ADE80),
    text: Color(0xFFF1FBF5),
    textMuted: Color(0xFF8CA697),
    waveTop: Color(0x2816A34A),
    waveBottom: Color(0x3D22C55E),
    warning: Color(0xFFF59E0B),
    danger: Color(0xFFFB7185),
  );

  static const light = AppPalette(
    isDark: false,
    bg: Color(0xFFF6FBF8),
    card: Color(0xFFFFFFFF),
    cardSoft: Color(0xFFEAF7EF),
    border: Color(0xFFD5EADF),
    pillBg: Color(0xFFDDF3E5),
    navBg: Color(0xFFFFFFFF),
    primary: Color(0xFF16A34A),
    primaryBright: Color(0xFF22C55E),
    text: Color(0xFF0B1F14),
    textMuted: Color(0xFF5A7364),
    waveTop: Color(0x2216A34A),
    waveBottom: Color(0x3822C55E),
    warning: Color(0xFFD97706),
    danger: Color(0xFFE11D48),
  );

  static AppPalette of(bool isDark) => isDark ? dark : light;
}

class EmeraldWaveBackground extends StatelessWidget {
  const EmeraldWaveBackground({
    super.key,
    required this.palette,
    required this.child,
    this.showBottomWave = true,
  });

  final AppPalette palette;
  final Widget child;
  final bool showBottomWave;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: ColoredBox(color: palette.bg),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _WaveBackdropPainter(
                palette: palette,
                showBottomWave: showBottomWave,
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _WaveBackdropPainter extends CustomPainter {
  const _WaveBackdropPainter({
    required this.palette,
    required this.showBottomWave,
  });

  final AppPalette palette;
  final bool showBottomWave;

  @override
  void paint(Canvas canvas, Size size) {
    // Soft ambient radial glow behind battery hero
    final glowRect = Rect.fromCircle(
      center: Offset(size.width * 0.5, size.height * 0.28),
      radius: size.width * 0.72,
    );
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = RadialGradient(
          colors: [
            palette.primary.withValues(alpha: palette.isDark ? 0.16 : 0.10),
            Colors.transparent,
          ],
        ).createShader(glowRect),
    );

    // Subtle upper side wave ribbon
    final topWave = Path()
      ..moveTo(0, size.height * 0.20)
      ..cubicTo(
        size.width * 0.28,
        size.height * 0.13,
        size.width * 0.65,
        size.height * 0.34,
        size.width,
        size.height * 0.24,
      )
      ..lineTo(size.width, size.height * 0.42)
      ..cubicTo(
        size.width * 0.68,
        size.height * 0.50,
        size.width * 0.25,
        size.height * 0.32,
        0,
        size.height * 0.38,
      )
      ..close();
    canvas.drawPath(
      topWave,
      Paint()..color = palette.waveTop,
    );

    if (showBottomWave) {
      final bottomWave = Path()
        ..moveTo(0, size.height * 0.90)
        ..cubicTo(
          size.width * 0.25,
          size.height * 0.84,
          size.width * 0.52,
          size.height * 0.98,
          size.width,
          size.height * 0.88,
        )
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(
        bottomWave,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              palette.waveBottom,
              palette.primary.withValues(alpha: palette.isDark ? 0.08 : 0.14),
            ],
          ).createShader(
            Rect.fromLTWH(0, size.height * 0.82, size.width, size.height * 0.18),
          ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WaveBackdropPainter oldDelegate) {
    return oldDelegate.palette.isDark != palette.isDark ||
        oldDelegate.showBottomWave != showBottomWave;
  }
}
