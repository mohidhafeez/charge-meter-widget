import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/battery_snapshot.dart';
import '../theme/app_palette.dart';

class HistorySpeedChart extends StatelessWidget {
  const HistorySpeedChart({
    super.key,
    required this.samples,
    required this.palette,
  });

  final List<ChargingSample> samples;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    if (samples.isEmpty) {
      return SizedBox(
        height: 170,
        child: Center(
          child: Text(
            'Plug in your phone to start recording charging speed.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: palette.textMuted),
          ),
        ),
      );
    }

    final maxW = samples.map((e) => e.powerWatts).reduce(math.max);
    final peakIdx = samples.indexWhere((e) => e.powerWatts == maxW);
    final ceilW = math.max(2.0, (maxW * 1.25).ceilToDouble());

    return SizedBox(
      height: 185,
      child: CustomPaint(
        painter: _HistoryChartPainter(
          samples: samples,
          peakIndex: peakIdx < 0 ? 0 : peakIdx,
          maxAxisW: ceilW,
          palette: palette,
        ),
        size: const Size(double.infinity, 185),
      ),
    );
  }
}

class _HistoryChartPainter extends CustomPainter {
  const _HistoryChartPainter({
    required this.samples,
    required this.peakIndex,
    required this.maxAxisW,
    required this.palette,
  });

  final List<ChargingSample> samples;
  final int peakIndex;
  final double maxAxisW;
  final AppPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    const leftPad = 34.0;
    const rightPad = 10.0;
    const topPad = 26.0;
    const bottomPad = 24.0;
    final chartW = size.width - leftPad - rightPad;
    final chartH = size.height - topPad - bottomPad;
    if (chartW <= 0 || chartH <= 0) return;

    final labelStyle = TextStyle(
      fontSize: 10.5,
      color: palette.textMuted,
      fontWeight: FontWeight.w500,
    );
    final gridPaint = Paint()
      ..color = palette.border.withValues(alpha: 0.7)
      ..strokeWidth = 1;

    // Draw 3 horizontal gridlines (max, mid, 0)
    for (var i = 0; i <= 2; i++) {
      final frac = i / 2.0;
      final y = topPad + chartH * (1 - frac);
      canvas.drawLine(Offset(leftPad, y), Offset(leftPad + chartW, y), gridPaint);
      final val = (maxAxisW * frac).round();
      final tp = TextPainter(
        text: TextSpan(text: '${val}W', style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, y - tp.height / 2));
    }

    // Map samples to points
    final pts = <Offset>[];
    final count = samples.length;
    for (var i = 0; i < count; i++) {
      final x = count == 1
          ? leftPad + chartW / 2
          : leftPad + (i / (count - 1)) * chartW;
      final norm = (samples[i].powerWatts / maxAxisW).clamp(0.0, 1.0);
      final y = topPad + (1 - norm) * chartH;
      pts.add(Offset(x, y));
    }

    // Smooth cubic path
    final linePath = Path()..moveTo(pts.first.dx, pts.first.dy);
    if (pts.length == 1) {
      linePath.lineTo(pts.first.dx + 0.5, pts.first.dy);
    } else {
      for (var i = 0; i < pts.length - 1; i++) {
        final p0 = pts[i];
        final p1 = pts[i + 1];
        final cx = (p0.dx + p1.dx) / 2;
        linePath.cubicTo(cx, p0.dy, cx, p1.dy, p1.dx, p1.dy);
      }
    }

    final fillPath = Path.from(linePath)
      ..lineTo(pts.last.dx, topPad + chartH)
      ..lineTo(pts.first.dx, topPad + chartH)
      ..close();

    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            palette.primary.withValues(alpha: palette.isDark ? 0.42 : 0.34),
            palette.primary.withValues(alpha: 0.02),
          ],
        ).createShader(Rect.fromLTWH(leftPad, topPad, chartW, chartH)),
    );

    canvas.drawPath(
      linePath,
      Paint()
        ..color = palette.primaryBright
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );

    // Highlight peak point & tooltip badge
    final peakPt = pts[peakIndex.clamp(0, pts.length - 1)];
    final peakW = samples[peakIndex.clamp(0, samples.length - 1)].powerWatts;

    canvas.drawLine(
      Offset(peakPt.dx, peakPt.dy),
      Offset(peakPt.dx, topPad + chartH),
      Paint()
        ..color = palette.primary.withValues(alpha: 0.35)
        ..strokeWidth = 1.2,
    );
    canvas.drawCircle(
      peakPt,
      6,
      Paint()..color = palette.primary.withValues(alpha: 0.28),
    );
    canvas.drawCircle(
      peakPt,
      3.5,
      Paint()..color = palette.primaryBright,
    );

    final badgeText = TextPainter(
      text: TextSpan(
        text: '${peakW.toStringAsFixed(1)} W',
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: palette.isDark ? const Color(0xFF04140B) : Colors.white,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final bw = badgeText.width + 14;
    final bh = badgeText.height + 6;
    final bx = (peakPt.dx - bw / 2).clamp(leftPad, size.width - bw);
    final by = math.max(0.0, peakPt.dy - bh - 8);
    final badgeRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(bx, by, bw, bh),
      const Radius.circular(999),
    );
    canvas.drawRRect(badgeRect, Paint()..color = palette.primary);
    badgeText.paint(canvas, Offset(bx + 7, by + 3));

    // X-axis time labels (start, mid, end)
    final labelIndices = count <= 2
        ? [0, count - 1]
        : [0, count ~/ 3, (count * 2) ~/ 3, count - 1];
    for (final idx in labelIndices.toSet()) {
      final dt = DateTime.fromMillisecondsSinceEpoch(samples[idx].timestampMs);
      final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
      final ap = dt.hour >= 12 ? 'PM' : 'AM';
      final tp = TextPainter(
        text: TextSpan(text: '$h$ap', style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      final lx = (pts[idx].dx - tp.width / 2).clamp(leftPad, size.width - tp.width);
      tp.paint(canvas, Offset(lx, topPad + chartH + 6));
    }
  }

  @override
  bool shouldRepaint(covariant _HistoryChartPainter oldDelegate) {
    return oldDelegate.samples != samples ||
        oldDelegate.palette.isDark != palette.isDark;
  }
}
