import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class BatteryLiquidGauge extends StatefulWidget {
  const BatteryLiquidGauge({
    super.key,
    required this.percent,
    required this.isCharging,
    required this.statusLabel,
    required this.accentColor,
    required this.isDark,
    this.size = 186,
  });

  final int percent;
  final bool isCharging;
  final String statusLabel;
  final Color accentColor;
  final bool isDark;
  final double size;

  @override
  State<BatteryLiquidGauge> createState() => _BatteryLiquidGaugeState();
}

class _BatteryLiquidGaugeState extends State<BatteryLiquidGauge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveCtrl;

  @override
  void initState() {
    super.initState();
    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat();
  }

  @override
  void dispose() {
    _waveCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.size * 0.82;
    final h = widget.size * 1.02;
    final pct = widget.percent.clamp(0, 100);

    return SizedBox(
      width: w,
      height: h,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: _waveCtrl,
            builder: (context, _) {
              return CustomPaint(
                size: Size(w, h),
                painter: _GlassBatteryPainter(
                  level: pct / 100.0,
                  phase: _waveCtrl.value * math.pi * 2,
                  accent: widget.accentColor,
                  isCharging: widget.isCharging,
                  isDark: widget.isDark,
                ),
              );
            },
          ),
          Padding(
            padding: EdgeInsets.only(top: h * 0.12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '$pct%',
                    style: TextStyle(
                      fontSize: (w * 0.30).clamp(28.0, 50.0),
                      height: 1.0,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: -1.0,
                      shadows: const [
                        Shadow(
                          color: Color(0x55000000),
                          blurRadius: 10,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: h * 0.03),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      widget.isCharging
                          ? Icons.bolt_rounded
                          : Icons.battery_std_rounded,
                      size: (w * 0.11).clamp(13.0, 18.0),
                      color: Colors.white.withValues(alpha: 0.95),
                    ),
                    const SizedBox(width: 2),
                    Text(
                      widget.statusLabel,
                      style: TextStyle(
                        fontSize: (w * 0.092).clamp(11.0, 15.0),
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.95),
                        shadows: const [
                          Shadow(
                            color: Color(0x44000000),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GlassBatteryPainter extends CustomPainter {
  _GlassBatteryPainter({
    required this.level,
    required this.phase,
    required this.accent,
    required this.isCharging,
    required this.isDark,
  });

  final double level;
  final double phase;
  final Color accent;
  final bool isCharging;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final capW = w * 0.34;
    final capH = h * 0.085;
    final capRect = RRect.fromRectAndCorners(
      Rect.fromLTWH((w - capW) / 2, h * 0.02, capW, capH),
      topLeft: Radius.circular(capH * 0.45),
      topRight: Radius.circular(capH * 0.45),
      bottomLeft: Radius.circular(capH * 0.15),
      bottomRight: Radius.circular(capH * 0.15),
    );

    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.07, h * 0.095, w * 0.86, h * 0.86),
      Radius.circular(w * 0.15),
    );

    // Outer ambient emerald glow
    canvas.drawRRect(
      bodyRect.inflate(6),
      Paint()
        ..color = accent.withValues(alpha: isDark ? 0.24 : 0.16)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );

    // Metallic cap
    canvas.drawRRect(
      capRect,
      Paint()
        ..shader = LinearGradient(
          colors: isDark
              ? const [Color(0xFF4B5563), Color(0xFF9CA3AF), Color(0xFF374151)]
              : const [Color(0xFF94A3B8), Color(0xFFE2E8F0), Color(0xFF64748B)],
        ).createShader(capRect.outerRect),
    );

    // Glass shell interior
    canvas.drawRRect(
      bodyRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? [const Color(0xE60B1D14), const Color(0xE6040D09)]
              : [const Color(0xFFEBF4EF), const Color(0xFFD5E7DD)],
        ).createShader(bodyRect.outerRect),
    );

    // Liquid fill clipped inside inner glass chamber
    final innerRect = RRect.fromRectAndRadius(
      bodyRect.outerRect.deflate(6),
      Radius.circular(w * 0.12),
    );

    canvas.save();
    canvas.clipRRect(innerRect);

    final fillClamped = level.clamp(0.06, 1.0);
    final fillTop = innerRect.bottom - innerRect.height * fillClamped;
    final amp = isCharging ? 4.5 : 2.0;

    // Back translucent wave
    final backWave = Path()..moveTo(innerRect.left, innerRect.bottom);
    for (var x = innerRect.left; x <= innerRect.right; x += 4) {
      final norm = (x - innerRect.left) / innerRect.width;
      final y = fillTop + math.sin(norm * math.pi * 2 + phase + 1.4) * amp;
      backWave.lineTo(x, y - 2);
    }
    backWave
      ..lineTo(innerRect.right, innerRect.bottom)
      ..close();
    canvas.drawPath(
      backWave,
      Paint()..color = accent.withValues(alpha: 0.45),
    );

    // Front glowing liquid wave
    final wavePath = Path()..moveTo(innerRect.left, innerRect.bottom);
    for (var x = innerRect.left; x <= innerRect.right; x += 4) {
      final norm = (x - innerRect.left) / innerRect.width;
      final y = fillTop + math.sin(norm * math.pi * 2 + phase) * amp;
      wavePath.lineTo(x, y);
    }
    wavePath
      ..lineTo(innerRect.right, innerRect.bottom)
      ..close();

    canvas.drawPath(
      wavePath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(accent, Colors.white, 0.25)!,
            accent,
            Color.lerp(accent, const Color(0xFF044E26), 0.55)!,
          ],
        ).createShader(
          Rect.fromLTRB(
            innerRect.left,
            fillTop,
            innerRect.right,
            innerRect.bottom,
          ),
        ),
    );

    // Subtle rising bubbles when charging
    if (isCharging) {
      final bubblePaint = Paint()..color = Colors.white.withValues(alpha: 0.30);
      for (var i = 0; i < 6; i++) {
        final progress = ((phase / (math.pi * 2)) + i * 0.17) % 1.0;
        final bx = innerRect.left + innerRect.width * (0.18 + (i % 4) * 0.22);
        final by = innerRect.bottom - (innerRect.height * fillClamped) * progress;
        if (by > fillTop + 6) {
          canvas.drawCircle(Offset(bx, by), 2.5 + (i % 3) * 1.3, bubblePaint);
        }
      }
    }

    // Specular liquid meniscus line
    final meniscus = Path();
    for (var x = innerRect.left; x <= innerRect.right; x += 4) {
      final norm = (x - innerRect.left) / innerRect.width;
      final y = fillTop + math.sin(norm * math.pi * 2 + phase) * amp;
      if (x == innerRect.left) {
        meniscus.moveTo(x, y);
      } else {
        meniscus.lineTo(x, y);
      }
    }
    canvas.drawPath(
      meniscus,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.48)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Left glass vertical highlight
    final shineRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        innerRect.left + innerRect.width * 0.08,
        innerRect.top + innerRect.height * 0.05,
        innerRect.width * 0.11,
        innerRect.height * 0.88,
      ),
      const Radius.circular(12),
    );
    canvas.drawRRect(
      shineRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.34),
            Colors.white.withValues(alpha: 0.05),
          ],
        ).createShader(shineRect.outerRect),
    );

    canvas.restore();

    // Crisp glass rim border
    canvas.drawRRect(
      bodyRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xCCFFFFFF), Color(0x5586EFAC), Color(0xAA4ADE80)]
              : const [Color(0xFFFFFFFF), Color(0x8816A34A), Color(0xAA4ADE80)],
        ).createShader(bodyRect.outerRect),
    );
  }

  @override
  bool shouldRepaint(covariant _GlassBatteryPainter oldDelegate) {
    return oldDelegate.level != level ||
        oldDelegate.phase != phase ||
        oldDelegate.accent != accent ||
        oldDelegate.isCharging != isCharging ||
        oldDelegate.isDark != isDark;
  }
}
