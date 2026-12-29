import 'package:material_ui/material_ui.dart';

import '../models/battery_snapshot.dart';

enum PreviewWidgetSize { compact, standard, large }

class WidgetPreviewCard extends StatelessWidget {
  const WidgetPreviewCard({
    super.key,
    required this.snapshot,
    required this.widgetTheme,
    required this.tempUnit,
    required this.voltageUnit,
    required this.accentColor,
    required this.onTapRefresh,
    this.previewSize = PreviewWidgetSize.standard,
  });

  final BatterySnapshot snapshot;
  final String widgetTheme;
  final String tempUnit;
  final String voltageUnit;
  final Color accentColor;
  final VoidCallback onTapRefresh;
  final PreviewWidgetSize previewSize;

  @override
  Widget build(BuildContext context) {
    final isLight = widgetTheme == 'light';
    final isGlass = widgetTheme == 'glass';

    final bgGradient = isLight
        ? const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFFFFF), Color(0xFFEBF7EF)],
          )
        : isGlass
            ? const LinearGradient(
                colors: [Color(0xB807160F), Color(0xB807160F)],
              )
            : const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF040D09), Color(0xFF071A11)],
              );
    final borderColor = isLight
        ? const Color(0x3316A34A)
        : isGlass
            ? const Color(0x554ADE80)
            : const Color(0x4022C55E);
    final primaryText =
        isLight ? const Color(0xFF0B1F14) : const Color(0xFFF1FBF5);
    final secondaryText =
        isLight ? const Color(0xFF4B6356) : const Color(0xFF8CA697);
    final tileBg = isLight ? const Color(0xFFFFFFFF) : const Color(0x1A22C55E);
    final tileBorder =
        isLight ? const Color(0x2216A34A) : const Color(0x2E4ADE80);

    final voltsText = snapshot.formatVoltage(voltageUnit);
    final tempText = snapshot.formatTemp(tempUnit);

    return Container(
      width: previewSize == PreviewWidgetSize.compact ? 190 : double.infinity,
      decoration: BoxDecoration(
        gradient: bgGradient,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isLight ? 0.08 : 0.30),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: EdgeInsets.symmetric(
        horizontal: previewSize == PreviewWidgetSize.compact ? 12 : 16,
        vertical: previewSize == PreviewWidgetSize.compact ? 10 : 12,
      ),
      child: switch (previewSize) {
        PreviewWidgetSize.compact => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(Icons.bolt_rounded, size: 14, color: accentColor),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '${snapshot.levelPercent}%',
                      style: TextStyle(
                        color: primaryText,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    snapshot.formattedWatts,
                    style: TextStyle(
                      color: primaryText,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 4),
                  GestureDetector(
                    onTap: onTapRefresh,
                    child: Icon(Icons.refresh_rounded,
                        size: 16, color: secondaryText),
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
                      fontSize: 22,
                      height: 1.0,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 3),
                  Text(
                    'mA',
                    style: TextStyle(
                      color: secondaryText,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    snapshot.formattedTime.substring(0, 5),
                    style: TextStyle(color: secondaryText, fontSize: 10),
                  ),
                ],
              ),
            ],
          ),
        PreviewWidgetSize.standard => Column(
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
                        letterSpacing: 0.4,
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
                      child: Icon(Icons.refresh_rounded,
                          size: 18, color: secondaryText),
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
                      fontSize: 28,
                      height: 1.0,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 4),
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
                borderRadius: BorderRadius.circular(5),
                child: LinearProgressIndicator(
                  minHeight: 5,
                  value: (snapshot.levelPercent / 100).clamp(0.0, 1.0),
                  backgroundColor: const Color(0x2E64748B),
                  valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                ),
              ),
              const SizedBox(height: 7),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '$voltsText  ·  $tempText',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: secondaryText, fontSize: 10.5),
                    ),
                  ),
                  Text(
                    snapshot.formattedTime,
                    style: TextStyle(color: secondaryText, fontSize: 10.5),
                  ),
                ],
              ),
            ],
          ),
        PreviewWidgetSize.large => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(Icons.bolt_rounded, size: 17, color: accentColor),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      snapshot.widgetHeader,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: accentColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    snapshot.formattedTime,
                    style: TextStyle(color: secondaryText, fontSize: 10.5),
                  ),
                  const SizedBox(width: 6),
                  InkWell(
                    onTap: onTapRefresh,
                    borderRadius: BorderRadius.circular(12),
                    child: Icon(Icons.refresh_rounded,
                        size: 19, color: secondaryText),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    snapshot.formattedMaSigned,
                    style: TextStyle(
                      color: accentColor,
                      fontSize: 32,
                      height: 1.0,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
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
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${snapshot.levelPercent}%',
                        style: TextStyle(
                          color: primaryText,
                          fontSize: 22,
                          height: 1.0,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        snapshot.formattedWatts,
                        style: TextStyle(
                          color: secondaryText,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: LinearProgressIndicator(
                  minHeight: 6,
                  value: (snapshot.levelPercent / 100).clamp(0.0, 1.0),
                  backgroundColor: const Color(0x2E64748B),
                  valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  for (final tile in [
                    ('Voltage', voltsText),
                    ('Temp', tempText),
                    ('Health', snapshot.healthLabel),
                  ])
                    Expanded(
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 7),
                        decoration: BoxDecoration(
                          color: tileBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: tileBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tile.$1,
                              style: TextStyle(
                                  color: secondaryText, fontSize: 9.5),
                            ),
                            Text(
                              tile.$2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: primaryText,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
      },
    );
  }
}
