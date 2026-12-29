import 'package:material_ui/material_ui.dart';

import '../models/battery_snapshot.dart';
import '../theme/app_palette.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.appInfo,
    required this.snapshot,
    required this.settings,
    required this.widgetStatus,
    required this.hasNotifPermission,
    required this.palette,
    required this.onSaveSettings,
    required this.onOpenWidgetSheet,
    required this.onToggleLiveMonitor,
    required this.onRequestNotifications,
    required this.onRequestBatteryUnrestricted,
    required this.onRequestExactAlarms,
    required this.onSyncWidget,
    required this.onOpenAbout,
  });

  final AppInfo appInfo;
  final BatterySnapshot? snapshot;
  final ChargeSettings settings;
  final WidgetStatus widgetStatus;
  final bool hasNotifPermission;
  final AppPalette palette;
  final Future<void> Function(ChargeSettings) onSaveSettings;
  final VoidCallback onOpenWidgetSheet;
  final Future<void> Function(bool) onToggleLiveMonitor;
  final Future<void> Function() onRequestNotifications;
  final Future<void> Function() onRequestBatteryUnrestricted;
  final Future<void> Function() onRequestExactAlarms;
  final Future<void> Function() onSyncWidget;
  final VoidCallback onOpenAbout;

  void _showChoiceSheet<T>({
    required BuildContext context,
    required String title,
    required List<(T value, String label, String? subtitle)> options,
    required T selected,
    required Future<void> Function(T) onSelected,
  }) {
    final p = palette;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.card,
      showDragHandle: true,
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: p.text,
                    ),
                  ),
                ),
                for (final opt in options)
                  ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    title: Text(
                      opt.$2,
                      style: TextStyle(
                        fontWeight: opt.$1 == selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: p.text,
                      ),
                    ),
                    subtitle: opt.$3 != null
                        ? Text(
                            opt.$3!,
                            style: TextStyle(fontSize: 12, color: p.textMuted),
                          )
                        : null,
                    trailing: opt.$1 == selected
                        ? Icon(Icons.check_circle_rounded, color: p.primary)
                        : null,
                    onTap: () async {
                      Navigator.pop(ctx);
                      await onSelected(opt.$1);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showNotificationsSheet(BuildContext context) {
    final p = palette;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.card,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Live Monitor & Permissions',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: p.text,
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Real-time Live Monitor',
                    style: TextStyle(color: p.text, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Keeps the home screen widget live while screen is on',
                    style: TextStyle(fontSize: 12, color: p.textMuted),
                  ),
                  value: settings.liveMonitorEnabled,
                  activeThumbColor: p.primary,
                  onChanged: (v) async {
                    Navigator.pop(ctx);
                    await onToggleLiveMonitor(v);
                  },
                ),
                const SizedBox(height: 6),
                _statusRow(
                  p,
                  widgetStatus.monitorRunning
                      ? 'Live service is running (${settings.refreshIntervalSec}s)'
                      : 'Live service stopped — AlarmManager watchdog active',
                  widgetStatus.monitorRunning ? p.primary : p.warning,
                ),
                if (widgetStatus.lastServiceError != null &&
                    widgetStatus.lastServiceError!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _statusRow(
                    p,
                    'Last error: ${widgetStatus.lastServiceError}',
                    p.danger,
                  ),
                ],
                const SizedBox(height: 14),
                if (!hasNotifPermission) ...[
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        Navigator.pop(ctx);
                        await onRequestNotifications();
                      },
                      icon: const Icon(Icons.notifications_active_rounded, size: 18),
                      label: const Text('Allow Notifications'),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                if (widgetStatus.batteryOptimized) ...[
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        Navigator.pop(ctx);
                        await onRequestBatteryUnrestricted();
                      },
                      icon: const Icon(Icons.battery_saver_rounded, size: 18),
                      label: const Text('Allow Unrestricted Battery'),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                if (!widgetStatus.exactAlarmAllowed) ...[
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        Navigator.pop(ctx);
                        await onRequestExactAlarms();
                      },
                      icon: const Icon(Icons.alarm_rounded, size: 18),
                      label: const Text('Allow Exact Alarms (background ticks)'),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await onSyncWidget();
                    },
                    icon: const Icon(Icons.sync_rounded, size: 18),
                    label: const Text('Sync & Restart Live Monitor'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _statusRow(AppPalette p, String text, Color color) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final themeLabel = switch (settings.widgetTheme) {
      'light' => 'Light',
      'glass' => 'Glass',
      _ => 'Dark',
    };
    final signLabel = switch (settings.signMode) {
      'normal' => 'Normal',
      'inverted' => 'Inverted',
      _ => 'Auto',
    };
    final unitLabel = switch (settings.unitMode) {
      'ua' => 'µA → mA',
      'ma' => 'mA',
      _ => 'Auto',
    };
    final modeLabel =
        settings.monitorMode == 'charging' ? 'Charging only' : 'Always (screen on)';

    return ColoredBox(
      color: p.bg,
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Settings',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      color: p.text,
                    ),
                  ),
                  const SizedBox(height: 14),
                  // App summary card
                  InkWell(
                    onTap: onOpenAbout,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: p.card,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: p.border),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: p.primary,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              Icons.bolt_rounded,
                              size: 28,
                              color: p.isDark ? const Color(0xFF04140B) : Colors.white,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Battery Monitor',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: p.text,
                                  ),
                                ),
                                Text(
                                  'Version ${appInfo.versionName}',
                                  style: TextStyle(fontSize: 12, color: p.textMuted),
                                ),
                              ],
                            ),
                          ),
                          Icon(Icons.chevron_right_rounded, color: p.textMuted),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  _sectionLabel('Display'),
                  _groupCard(
                    p,
                    [
                      _settingRow(
                        p,
                        icon: Icons.widgets_outlined,
                        title: 'Add Widget',
                        trailingText: widgetStatus.widgetCount > 0
                            ? '${widgetStatus.widgetCount} active'
                            : null,
                        onTap: onOpenWidgetSheet,
                      ),
                      _settingRow(
                        p,
                        icon: Icons.contrast_rounded,
                        title: 'Widget Theme',
                        pillText: themeLabel,
                        onTap: () => _showChoiceSheet<String>(
                          context: context,
                          title: 'Widget Theme',
                          selected: settings.widgetTheme,
                          options: const [
                            ('dark', 'Dark', 'Deep emerald card'),
                            ('glass', 'Glass', 'Translucent frosted emerald'),
                            ('light', 'Light', 'Crisp white emerald card'),
                          ],
                          onSelected: (v) => onSaveSettings(
                            settings.copyWith(widgetTheme: v),
                          ),
                        ),
                      ),
                      _settingRow(
                        p,
                        icon: Icons.thermostat_rounded,
                        title: 'Temperature Unit',
                        trailingText: '°${settings.tempUnit}',
                        onTap: () => _showChoiceSheet<String>(
                          context: context,
                          title: 'Temperature Unit',
                          selected: settings.tempUnit,
                          options: const [
                            ('C', 'Celsius (°C)', null),
                            ('F', 'Fahrenheit (°F)', null),
                          ],
                          onSelected: (v) => onSaveSettings(
                            settings.copyWith(tempUnit: v),
                          ),
                        ),
                      ),
                      _settingRow(
                        p,
                        icon: Icons.bolt_rounded,
                        title: 'Voltage Unit',
                        trailingText: settings.voltageUnit,
                        onTap: () => _showChoiceSheet<String>(
                          context: context,
                          title: 'Voltage Unit',
                          selected: settings.voltageUnit,
                          options: const [
                            ('V', 'Volts (V)', null),
                            ('mV', 'Millivolts (mV)', null),
                          ],
                          onSelected: (v) => onSaveSettings(
                            settings.copyWith(voltageUnit: v),
                          ),
                        ),
                      ),
                      _settingRow(
                        p,
                        icon: Icons.schedule_rounded,
                        title: 'Refresh Interval',
                        trailingText: '${settings.refreshIntervalSec}s',
                        onTap: () => _showChoiceSheet<int>(
                          context: context,
                          title: 'Refresh Interval',
                          selected: settings.refreshIntervalSec,
                          options: const [
                            (2, '2 seconds', 'Fastest real-time updates'),
                            (3, '3 seconds', 'Balanced responsiveness'),
                            (5, '5 seconds', 'Lower battery usage'),
                            (10, '10 seconds', 'Power saving'),
                          ],
                          onSelected: (v) => onSaveSettings(
                            settings.copyWith(refreshIntervalSec: v),
                          ),
                        ),
                      ),
                      _settingRow(
                        p,
                        icon: Icons.swap_horiz_rounded,
                        title: 'Sign Polarity',
                        trailingText: signLabel,
                        isLast: true,
                        onTap: () => _showChoiceSheet<String>(
                          context: context,
                          title: 'Current Sign Polarity',
                          selected: settings.signMode,
                          options: const [
                            ('auto', 'Auto', 'Matches charging / discharging state'),
                            ('normal', 'Normal', 'Use raw sensor polarity'),
                            ('inverted', 'Inverted', 'Flip + / - values'),
                          ],
                          onSelected: (v) => onSaveSettings(
                            settings.copyWith(signMode: v),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _sectionLabel('Advanced'),
                  _groupCard(
                    p,
                    [
                      _settingRow(
                        p,
                        icon: Icons.speed_rounded,
                        title: 'Charging Speed Detection',
                        trailingText: modeLabel,
                        onTap: () => _showChoiceSheet<String>(
                          context: context,
                          title: 'Live Update Mode',
                          selected: settings.monitorMode,
                          options: const [
                            ('always', 'Always (screen on)',
                                'Updates live whenever screen is awake'),
                            ('charging', 'Charging only',
                                'Only runs live monitor while plugged in'),
                          ],
                          onSelected: (v) => onSaveSettings(
                            settings.copyWith(monitorMode: v),
                          ),
                        ),
                      ),
                      _settingRow(
                        p,
                        icon: Icons.tune_rounded,
                        title: 'Battery Calibration',
                        trailingText: unitLabel,
                        onTap: () => _showChoiceSheet<String>(
                          context: context,
                          title: 'Sensor Unit Calibration',
                          selected: settings.unitMode,
                          options: [
                            (
                              'auto',
                              'Auto',
                              snapshot != null
                                  ? 'Detected: ${snapshot!.detectedUnit} (raw ${snapshot!.rawCurrentNow})'
                                  : 'Automatically detect µA vs mA',
                            ),
                            ('ua', 'µA → mA', 'Divide raw sensor reading by 1000'),
                            ('ma', 'mA', 'Use raw sensor reading directly'),
                          ],
                          onSelected: (v) => onSaveSettings(
                            settings.copyWith(unitMode: v),
                          ),
                        ),
                      ),
                      _settingRow(
                        p,
                        icon: Icons.notifications_none_rounded,
                        title: 'Notification Settings',
                        trailingText: (!hasNotifPermission ||
                                widgetStatus.batteryOptimized ||
                                !widgetStatus.exactAlarmAllowed)
                            ? 'Action'
                            : 'OK',
                        isLast: true,
                        onTap: () => _showNotificationsSheet(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // Bottom Dark Mode toggle matching mockup
                  Material(
                    color: p.card,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(color: p.border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 6),
                      child: SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        secondary: Icon(Icons.dark_mode_outlined,
                            color: p.primary, size: 22),
                        title: Text(
                          'Dark Mode',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: p.text,
                          ),
                        ),
                        value: settings.darkMode,
                        activeThumbColor: Colors.white,
                        activeTrackColor: p.primary,
                        onChanged: (v) => onSaveSettings(
                          settings.copyWith(darkMode: v),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: palette.textMuted,
        ),
      ),
    );
  }

  Widget _groupCard(AppPalette p, List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.border),
      ),
      child: Column(children: children),
    );
  }

  Widget _settingRow(
    AppPalette p, {
    required IconData icon,
    required String title,
    String? trailingText,
    String? pillText,
    bool isLast = false,
    required VoidCallback onTap,
  }) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Icon(icon, size: 21, color: p.primary),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    title,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: p.text,
                    ),
                  ),
                ),
                if (pillText != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: p.pillBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      pillText,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: p.primary,
                      ),
                    ),
                  )
                else if (trailingText != null)
                  Flexible(
                    child: Text(
                      trailingText,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: p.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right_rounded, size: 20, color: p.textMuted),
              ],
            ),
          ),
        ),
        if (!isLast)
          Divider(
            height: 1,
            indent: 48,
            endIndent: 14,
            color: p.border.withValues(alpha: 0.65),
          ),
      ],
    );
  }
}
