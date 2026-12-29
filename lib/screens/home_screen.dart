import 'package:material_ui/material_ui.dart';

import '../models/battery_snapshot.dart';
import '../theme/app_palette.dart';
import '../widgets/battery_liquid_gauge.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.snapshot,
    required this.settings,
    required this.palette,
    required this.chargedTodayMah,
    required this.onRefresh,
    required this.onOpenSettings,
    required this.onOpenWidgetSheet,
  });

  final BatterySnapshot? snapshot;
  final ChargeSettings settings;
  final AppPalette palette;
  final int chargedTodayMah;
  final Future<void> Function() onRefresh;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenWidgetSheet;

  @override
  Widget build(BuildContext context) {
    final snap = snapshot;
    final accent = _accentFor(snap);
    final percent = snap?.levelPercent ?? 0;
    final statusText = snap?.statusLabel ?? 'Waiting';
    final speedTitle = snap?.speedLabel ?? 'Battery';
    final wattsText = snap?.formattedWatts ?? '-- W';
    final maText = snap != null ? '${snap.formattedMaSigned} mA' : '-- mA';
    final voltsText = snap?.formatVoltage(settings.voltageUnit) ?? '-- V';
    final tempText = snap?.formatTemp(settings.tempUnit) ?? '-- °C';
    final todayValue = chargedTodayMah > 0
        ? '$chargedTodayMah mAh'
        : (snap?.chargeCounterMah != null ? '${snap!.chargeCounterMah} mAh' : '0 mAh');
    final todayLabel = chargedTodayMah > 0 ? 'Charged Today' : 'Charge Counter';
    final healthText = snap?.healthLabel ?? 'Unknown';

    return EmeraldWaveBackground(
      palette: palette,
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: palette.primary,
          onRefresh: onRefresh,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 680;
              final isCompact = constraints.maxWidth < 360;
              final gaugeSize = isWide
                  ? (constraints.maxHeight * 0.44).clamp(175.0, 235.0)
                  : (constraints.maxWidth * 0.52).clamp(150.0, 215.0);

              final gaugeBlock = Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  BatteryLiquidGauge(
                    percent: percent,
                    isCharging: snap?.isCharging ?? false,
                    statusLabel: statusText,
                    accentColor: accent,
                    isDark: palette.isDark,
                    size: gaugeSize,
                  ),
                  SizedBox(height: isCompact ? 14 : 20),
                  _buildStatusPill(
                    accent: accent,
                    title: speedTitle,
                    subtitle: '≈ $wattsText  •  $maText',
                    isCharging: snap?.isCharging ?? false,
                    powerWatts: snap?.powerWatts ?? 0,
                  ),
                ],
              );

              final gridBlock = _buildMetricGrid(
                isCompact: isCompact,
                voltsText: voltsText,
                tempText: tempText,
                todayValue: todayValue,
                todayLabel: todayLabel,
                healthText: healthText,
              );

              return SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  isCompact ? 14 : 20,
                  10,
                  isCompact ? 14 : 20,
                  24,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 920),
                    child: Column(
                      children: [
                        // Top bar matching mockup
                        Row(
                          children: [
                            Icon(
                              Icons.bolt_rounded,
                              color: palette.primaryBright,
                              size: 26,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Battery Monitor',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: isCompact ? 18 : 20,
                                  fontWeight: FontWeight.w700,
                                  color: palette.text,
                                  letterSpacing: -0.3,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Home screen widget',
                              onPressed: onOpenWidgetSheet,
                              icon: Icon(
                                Icons.widgets_outlined,
                                color: palette.text,
                                size: 22,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Settings',
                              onPressed: onOpenSettings,
                              icon: Icon(
                                Icons.settings_outlined,
                                color: palette.text,
                                size: 23,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: isWide ? 24 : (isCompact ? 14 : 22)),
                        if (isWide)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(flex: 5, child: gaugeBlock),
                              const SizedBox(width: 28),
                              Expanded(flex: 6, child: gridBlock),
                            ],
                          )
                        else ...[
                          gaugeBlock,
                          SizedBox(height: isCompact ? 16 : 22),
                          gridBlock,
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildStatusPill({
    required Color accent,
    required String title,
    required String subtitle,
    required bool isCharging,
    required double powerWatts,
  }) {
    final bars = !isCharging
        ? 1
        : powerWatts >= 20
            ? 4
            : powerWatts >= 10
                ? 3
                : 2;

    return InkWell(
      onTap: onOpenWidgetSheet,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 360),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: palette.pillBg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: accent.withValues(alpha: 0.28)),
        ),
        child: Row(
          children: [
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.bolt_rounded, size: 17, color: accent),
                      const SizedBox(width: 3),
                      Flexible(
                        child: Text(
                          title,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: palette.isDark ? palette.primaryBright : palette.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Icon(
                        Icons.info_outline_rounded,
                        size: 14,
                        color: palette.textMuted,
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: palette.text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 1; i <= 4; i++)
                  Container(
                    width: 4,
                    height: 6.0 + i * 3.5,
                    margin: const EdgeInsets.only(left: 2),
                    decoration: BoxDecoration(
                      color: i <= bars
                          ? accent
                          : palette.textMuted.withValues(alpha: 0.28),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricGrid({
    required bool isCompact,
    required String voltsText,
    required String tempText,
    required String todayValue,
    required String todayLabel,
    required String healthText,
  }) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: isCompact ? 10 : 12,
      mainAxisSpacing: isCompact ? 10 : 12,
      childAspectRatio: isCompact ? 1.55 : 1.72,
      children: [
        _MetricCard(
          palette: palette,
          icon: Icons.bolt_rounded,
          value: voltsText,
          label: 'Voltage',
        ),
        _MetricCard(
          palette: palette,
          icon: Icons.thermostat_rounded,
          value: tempText,
          label: 'Temperature',
        ),
        _MetricCard(
          palette: palette,
          icon: Icons.battery_charging_full_rounded,
          value: todayValue,
          label: todayLabel,
        ),
        _MetricCard(
          palette: palette,
          icon: Icons.favorite_border_rounded,
          value: healthText,
          label: 'Health',
        ),
      ],
    );
  }

  Color _accentFor(BatterySnapshot? snap) {
    if (snap == null) return palette.primary;
    if (snap.isFull && snap.isPlugged) return const Color(0xFF38BDF8);
    if (snap.isCharging) return palette.primary;
    return palette.danger;
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.palette,
    required this.icon,
    required this.value,
    required this.label,
  });

  final AppPalette palette;
  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border),
        boxShadow: palette.isDark
            ? null
            : [
                BoxShadow(
                  color: const Color(0xFF0E7A3A).withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: palette.pillBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 19, color: palette.primary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: palette.text,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: palette.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
