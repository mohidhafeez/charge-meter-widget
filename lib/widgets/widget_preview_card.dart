import 'package:material_ui/material_ui.dart';

import '../models/battery_snapshot.dart';

class WidgetPreviewCard extends StatelessWidget {
  const WidgetPreviewCard({
    super.key,
    required this.snapshot,
    required this.widgetTheme,
    required this.accentColor,
    required this.onTapRefresh,
  });

  final BatterySnapshot snapshot;
  final String widgetTheme;
  final Color accentColor;
  final VoidCallback onTapRefresh;

  @override
  Widget build(BuildContext context) {
    final isLight = widgetTheme == 'light';
    final isGlass = widgetTheme == 'glass';

    final bgColor = isLight
        ? const Color(0xF2FFFFFF)
        : isGlass
            ? const Color(0xB30B1220)
            : const Color(0xFF0F172A);
    final borderColor = isLight
        ? const Color(0x33CBD5E1)
        : isGlass
            ? const Color(0x4D94A3B8)
            : const Color(0x33475569);
    final primaryText =
        isLight ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final secondaryText =
        isLight ? const Color(0xFF475569) : const Color(0xFF94A3B8);

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.bolt_rounded, size: 15, color: accentColor),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  snapshot.widgetHeader,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: accentColor,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              Text(
                '${snapshot.levelPercent}%',
                style: TextStyle(
                  color: primaryText,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 4),
              InkWell(
                onTap: onTapRefresh,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: Icon(
                    Icons.refresh_rounded,
                    size: 18,
                    color: secondaryText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                snapshot.formattedMaSigned,
                style: TextStyle(
                  color: accentColor,
                  fontSize: 30,
                  height: 1.0,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(width: 5),
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  'mA',
                  style: TextStyle(
                    color: secondaryText,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  snapshot.formattedWatts,
                  style: TextStyle(
                    color: primaryText,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              minHeight: 4.5,
              value: (snapshot.levelPercent / 100).clamp(0.0, 1.0),
              backgroundColor: const Color(0x3364748B),
              valueColor: AlwaysStoppedAnimation<Color>(accentColor),
            ),
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${snapshot.formattedVolts}  ·  ${snapshot.formattedTemp}',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: secondaryText,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Text(
                snapshot.formattedTime,
                style: TextStyle(
                  color: secondaryText,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
