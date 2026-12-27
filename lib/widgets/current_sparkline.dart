import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class CurrentSparkline extends StatelessWidget {
  const CurrentSparkline({
    super.key,
    required this.samples,
    required this.accentColor,
  });

  final List<double> samples;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _SparklinePainter(
        samples: samples,
        accentColor: accentColor,
      ),
      size: const Size(double.infinity, 96),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  _SparklinePainter({
    required this.samples,
    required this.accentColor,
  });

  final List<double> samples;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    // Draw subtle horizontal guide lines
    final gridPaint = Paint()
      ..color = const Color(0x2294A3B8)
      ..strokeWidth = 1;
    for (var i = 1; i <= 2; i++) {
      final y = size.height * (i / 3);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    if (samples.length < 2) {
      final centerY = size.height / 2;
      final dashPaint = Paint()
        ..color = accentColor.withValues(alpha: 0.4)
        ..strokeWidth = 2;
      canvas.drawLine(Offset(0, centerY), Offset(size.width, centerY), dashPaint);
      return;
    }

    final absValues = samples.map((v) => v.abs()).toList();
    final minVal = absValues.reduce(math.min);
    final maxVal = absValues.reduce(math.max);
    final range = math.max(maxVal - minVal, 100.0);
    final topPad = 8.0;
    final bottomPad = 8.0;
    final drawHeight = size.height - topPad - bottomPad;

    final linePath = Path();
    final fillPath = Path();

    for (var i = 0; i < absValues.length; i++) {
      final x = (i / (absValues.length - 1)) * size.width;
      final normalized = ((absValues[i] - minVal) / range).clamp(0.0, 1.0);
      final y = topPad + (1.0 - normalized) * drawHeight;

      if (i == 0) {
        linePath.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        linePath.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }

    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          accentColor.withValues(alpha: 0.28),
          accentColor.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(fillPath, fillPaint);

    final linePaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(linePath, linePaint);

    // Highlight latest point
    final lastNorm = ((absValues.last - minVal) / range).clamp(0.0, 1.0);
    final lastY = topPad + (1.0 - lastNorm) * drawHeight;
    canvas.drawCircle(
      Offset(size.width - 2, lastY),
      5,
      Paint()..color = accentColor.withValues(alpha: 0.25),
    );
    canvas.drawCircle(
      Offset(size.width - 2, lastY),
      2.6,
      Paint()..color = accentColor,
    );
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) {
    return oldDelegate.samples != samples ||
        oldDelegate.accentColor != accentColor;
  }
}
