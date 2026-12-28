import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'models/battery_snapshot.dart';
import 'services/charge_bridge.dart';
import 'widgets/current_sparkline.dart';
import 'widgets/widget_preview_card.dart';

void main() {
  runApp(const ChargeMeterApp());
}

class ChargeMeterApp extends StatelessWidget {
  const ChargeMeterApp({super.key, this.bridge});

  final ChargeBridge? bridge;

  @override
  Widget build(BuildContext context) {
    final baseTheme = ThemeData(
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF10B981),
        brightness: Brightness.dark,
        surface: const Color(0xFF0B1220),
      ),
      scaffoldBackgroundColor: const Color(0xFF060B16),
      useMaterial3: true,
    );

    return MaterialApp(
      title: 'ChargeMeter',
      debugShowCheckedModeBanner: false,
      theme: baseTheme,
      home: ChargeDashboardPage(bridge: bridge ?? ChargeBridge()),
    );
  }
}

class ChargeDashboardPage extends StatefulWidget {
  const ChargeDashboardPage({super.key, required this.bridge});

  final ChargeBridge bridge;

  @override
  State<ChargeDashboardPage> createState() => _ChargeDashboardPageState();
}

class _ChargeDashboardPageState extends State<ChargeDashboardPage>
    with WidgetsBindingObserver {
  BatterySnapshot? _snapshot;
  ChargeSettings _settings = const ChargeSettings();
  WidgetStatus _widgetStatus = const WidgetStatus(widgetCount: 0, canPin: false);
  bool _hasNotifPermission = true;
  bool _loading = true;
  String? _statusMessage;

  final List<double> _historyMa = [];
  double? _peakMa;
  double? _minMa;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initialize();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshAll(syncWidget: false);
      _restartPolling();
    } else if (state == AppLifecycleState.paused) {
      _pollTimer?.cancel();
    }
  }

  Future<void> _initialize() async {
    try {
      final results = await Future.wait([
        widget.bridge.getSettings(),
        widget.bridge.getSnapshot(),
        widget.bridge.getWidgetStatus(),
        widget.bridge.hasNotificationPermission(),
      ]);
      if (!mounted) return;
      final loadedSettings = results[0] as ChargeSettings;
      final loadedSnapshot = results[1] as BatterySnapshot;
      final loadedWidgetStatus = results[2] as WidgetStatus;
      final hasPerm = results[3] as bool;

      setState(() {
        _settings = loadedSettings;
        _widgetStatus = loadedWidgetStatus;
        _hasNotifPermission = hasPerm;
        _loading = false;
        _recordSnapshot(loadedSnapshot);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _statusMessage = 'Running without native Android battery sensor.';
      });
    }
    _restartPolling();
  }

  void _restartPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(
      Duration(seconds: _settings.refreshIntervalSec.clamp(1, 30)),
      (_) => _refreshAll(syncWidget: false),
    );
  }

  void _recordSnapshot(BatterySnapshot snap) {
    _snapshot = snap;
    final val = snap.currentMa;
    _historyMa.add(val);
    if (_historyMa.length > 60) {
      _historyMa.removeAt(0);
    }
    final absVal = val.abs();
    _peakMa = _peakMa == null ? absVal : math.max(_peakMa!, absVal);
    _minMa = _minMa == null ? absVal : math.min(_minMa!, absVal);
  }

  Future<void> _refreshAll({bool syncWidget = true}) async {
    try {
      final snap = syncWidget
          ? await widget.bridge.refreshWidget()
          : await widget.bridge.getSnapshot();
      final ws = await widget.bridge.getWidgetStatus();
      final hasPerm = await widget.bridge.hasNotificationPermission();
      if (!mounted) return;
      setState(() {
        _recordSnapshot(snap);
        _widgetStatus = ws;
        _hasNotifPermission = hasPerm;
        if (syncWidget) {
          _statusMessage = 'Widget refreshed (${snap.formattedTime})';
        }
      });
    } catch (_) {
      // Ignore transient errors during polling
    }
  }

  Future<void> _saveSettings(ChargeSettings next) async {
    setState(() {
      _settings = next;
    });
    _restartPolling();
    try {
      final result = await widget.bridge.updateSettings(next);
      final ws = await widget.bridge.getWidgetStatus();
      if (!mounted) return;
      setState(() {
        _settings = result.settings;
        _widgetStatus = ws;
        _recordSnapshot(result.snapshot);
      });
    } catch (_) {
      // Keep optimistic state in UI
    }
  }

  Future<void> _toggleLiveMonitor(bool enabled) async {
    if (enabled && !_hasNotifPermission) {
      try {
        final granted = await widget.bridge.requestNotificationPermission();
        if (!mounted) return;
        setState(() {
          _hasNotifPermission = granted;
        });
      } catch (_) {}
    }
    await _saveSettings(_settings.copyWith(liveMonitorEnabled: enabled));
  }

  Future<void> _requestBatteryUnrestricted() async {
    try {
      await widget.bridge.requestIgnoreBatteryOptimization();
    } catch (_) {}
  }

  Future<void> _requestExactAlarms() async {
    try {
      await widget.bridge.requestExactAlarmPermission();
    } catch (_) {}
  }

  Future<void> _requestNotifications() async {
    try {
      final granted = await widget.bridge.requestNotificationPermission();
      if (!mounted) return;
      setState(() {
        _hasNotifPermission = granted;
      });
      await _refreshAll(syncWidget: true);
    } catch (_) {}
  }

  Future<void> _pinWidget() async {
    if (_settings.liveMonitorEnabled && !_hasNotifPermission) {
      await _requestNotifications();
    }
    try {
      final requested = await widget.bridge.requestPinWidget();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            requested
                ? 'Confirm adding ChargeMeter on your home screen.'
                : 'Long-press your home screen → Widgets → ChargeMeter.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Long-press your home screen → Widgets → ChargeMeter.'),
        ),
      );
    }
  }

  Color _accentFor(BatterySnapshot? snap) {
    if (snap == null) return const Color(0xFF10B981);
    if (snap.isFull && snap.isPlugged) return const Color(0xFF38BDF8);
    if (snap.isCharging && snap.powerWatts >= 15.0) {
      return const Color(0xFF10B981);
    }
    if (snap.isCharging && snap.powerWatts >= 7.5) {
      return const Color(0xFF22D3EE);
    }
    if (snap.isCharging) return const Color(0xFFF59E0B);
    return const Color(0xFFFB7185);
  }

  @override
  Widget build(BuildContext context) {
    final snap = _snapshot;
    final accent = _accentFor(snap);
    final avgAbs = _historyMa.isEmpty
        ? 0.0
        : _historyMa.map((v) => v.abs()).reduce((a, b) => a + b) /
            _historyMa.length;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.bolt_rounded, color: accent, size: 20),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ChargeMeter',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                Text(
                  'Live charging current & widget',
                  style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh now & update widget',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => _refreshAll(syncWidget: true),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () => _refreshAll(syncWidget: true),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: [
                  if (_statusMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        _statusMessage!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                    ),
                  _buildHeroCard(snap, accent),
                  const SizedBox(height: 14),
                  _buildSparklineCard(accent, avgAbs),
                  const SizedBox(height: 14),
                  _buildTelemetryGrid(snap, accent),
                  const SizedBox(height: 20),
                  _buildWidgetSection(snap, accent),
                  const SizedBox(height: 20),
                  _buildSettingsCard(accent),
                  const SizedBox(height: 14),
                  _buildTipCard(),
                ],
              ),
            ),
    );
  }

  Widget _buildHeroCard(BatterySnapshot? snap, Color accent) {
    final maText = snap?.formattedMaSigned ?? '--';
    final wattsText = snap?.formattedWatts ?? '-- W';
    final statusText = snap?.widgetHeader ?? 'WAITING';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: 0.18),
            const Color(0xFF0F172A),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      snap?.isCharging == true
                          ? Icons.bolt_rounded
                          : Icons.battery_std_rounded,
                      size: 14,
                      color: accent,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      statusText,
                      style: TextStyle(
                        color: accent,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                snap != null ? '${snap.levelPercent}%' : '--%',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFF8FAFC),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                maText,
                style: TextStyle(
                  fontSize: 48,
                  height: 1.0,
                  fontWeight: FontWeight.w800,
                  color: accent,
                  letterSpacing: -1.5,
                ),
              ),
              const SizedBox(width: 8),
              const Padding(
                padding: EdgeInsets.only(bottom: 7),
                child: Text(
                  'mA',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF94A3B8),
                  ),
                ),
              ),
              const Spacer(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    wattsText,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFF8FAFC),
                    ),
                  ),
                  const Text(
                    'Power',
                    style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              minHeight: 7,
              value: ((snap?.levelPercent ?? 0) / 100).clamp(0.0, 1.0),
              backgroundColor: const Color(0x3364748B),
              valueColor: AlwaysStoppedAnimation<Color>(accent),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSparklineCard(Color accent, double avgAbs) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x2294A3B8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Live Current History',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFE2E8F0),
                ),
              ),
              const Spacer(),
              Text(
                '${_historyMa.length} samples',
                style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          CurrentSparkline(samples: _historyMa, accentColor: accent),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _miniStat('Min', _minMa == null ? '--' : '${_minMa!.round()} mA'),
              _miniStat('Avg', '${avgAbs.round()} mA'),
              _miniStat(
                  'Peak', _peakMa == null ? '--' : '${_peakMa!.round()} mA'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Color(0xFFF1F5F9),
          ),
        ),
      ],
    );
  }

  Widget _buildTelemetryGrid(BatterySnapshot? snap, Color accent) {
    final counter = snap?.chargeCounterMah != null
        ? '${snap!.chargeCounterMah} mAh'
        : 'N/A';

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.85,
      children: [
        _metricTile(
          Icons.electric_bolt_rounded,
          'Voltage',
          snap?.formattedVolts ?? '-- V',
          const Color(0xFF38BDF8),
        ),
        _metricTile(
          Icons.thermostat_rounded,
          'Temperature',
          snap?.formattedTemp ?? '-- °C',
          const Color(0xFFF59E0B),
        ),
        _metricTile(
          Icons.battery_charging_full_rounded,
          'Charge Counter',
          counter,
          accent,
        ),
        _metricTile(
          Icons.health_and_safety_rounded,
          'Health / Tech',
          snap == null ? '--' : '${snap.healthLabel} · ${snap.technology}',
          const Color(0xFFA78BFA),
        ),
      ],
    );
  }

  Widget _metricTile(IconData icon, String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x2294A3B8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF94A3B8),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFFF8FAFC),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWidgetSection(BatterySnapshot? snap, Color accent) {
    final previewSnap = snap ??
        BatterySnapshot(
          currentMa: 2450,
          averageCurrentMa: 2380,
          rawCurrentNow: 2450000,
          voltageVolts: 4.42,
          powerWatts: 10.8,
          temperatureC: 33.4,
          levelPercent: 78,
          isCharging: true,
          isPlugged: true,
          isFull: false,
          pluggedType: 'AC',
          statusLabel: 'Charging',
          speedLabel: 'FAST CHARGE',
          healthLabel: 'Good',
          technology: 'Li-ion',
          chargeCounterMah: 3900,
          detectedUnit: 'µA → mA',
          timestampMs: DateTime.now().millisecondsSinceEpoch,
        );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0x2294A3B8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Home Screen Widget',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFF8FAFC),
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  _widgetStatus.widgetCount > 0
                      ? '${_widgetStatus.widgetCount} active'
                      : 'Not added yet',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFFCBD5E1),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          WidgetPreviewCard(
            snapshot: previewSnap,
            widgetTheme: _settings.widgetTheme,
            accentColor: accent,
            onTapRefresh: () => _refreshAll(syncWidget: true),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final theme in const [
                ('dark', 'Dark'),
                ('glass', 'Glass'),
                ('light', 'Light'),
              ])
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: ChoiceChip(
                      label: Center(child: Text(theme.$2)),
                      selected: _settings.widgetTheme == theme.$1,
                      onSelected: (_) => _saveSettings(
                        _settings.copyWith(widgetTheme: theme.$1),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _pinWidget,
                  icon: const Icon(Icons.add_to_home_screen_rounded, size: 18),
                  label: const Text('Add Widget'),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                onPressed: () => _refreshAll(syncWidget: true),
                icon: const Icon(Icons.sync_rounded, size: 18),
                label: const Text('Sync'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildMonitorStatusBanner(accent),
        ],
      ),
    );
  }

  Widget _buildMonitorStatusBanner(Color accent) {
    final running = _widgetStatus.monitorRunning;
    final statusColor = running ? accent : const Color(0xFFF59E0B);
    final statusText = running
        ? 'Live monitor active · every ${_settings.refreshIntervalSec}s'
        : _widgetStatus.widgetCount == 0
            ? 'Add the widget to start real-time updates'
            : !_settings.liveMonitorEnabled
                ? 'Live monitor is turned off'
                : _settings.monitorMode == 'charging' &&
                        _snapshot?.isPlugged != true
                    ? 'Waiting for charger (Charging-only mode)'
                    : 'Live monitor stopped — tap Sync to restart';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: statusColor.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  statusText,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (!_hasNotifPermission && _settings.liveMonitorEnabled) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _requestNotifications,
            icon: const Icon(Icons.notifications_active_rounded, size: 16),
            label: const Text('Allow notifications for live updates'),
          ),
        ],
        if (_widgetStatus.batteryOptimized && _settings.liveMonitorEnabled) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _requestBatteryUnrestricted,
            icon: const Icon(Icons.battery_saver_rounded, size: 16),
            label: const Text('Allow Unrestricted Battery (prevent kill)'),
          ),
        ],
        if (!_widgetStatus.exactAlarmAllowed && _settings.liveMonitorEnabled) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _requestExactAlarms,
            icon: const Icon(Icons.alarm_rounded, size: 16),
            label: const Text('Allow Exact Alarms (keep ticking when closed)'),
          ),
        ],
        if (_widgetStatus.lastServiceError != null &&
            _widgetStatus.lastServiceError!.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            'Last error: ${_widgetStatus.lastServiceError}',
            style: const TextStyle(fontSize: 11, color: Color(0xFFFB7185)),
          ),
        ],
      ],
    );
  }

  Widget _buildSettingsCard(Color accent) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0x2294A3B8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Settings & Calibration',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(0xFFF8FAFC),
            ),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Real-time Live Monitor'),
            subtitle: const Text(
              'Updates the widget live while the screen is on (pauses when screen turns off)',
              style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
            ),
            value: _settings.liveMonitorEnabled,
            activeThumbColor: accent,
            onChanged: _toggleLiveMonitor,
          ),
          if (_settings.liveMonitorEnabled) ...[
            const SizedBox(height: 4),
            const Text(
              'Update when',
              style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Always (screen on)'),
                  selected: _settings.monitorMode == 'always',
                  onSelected: (_) => _saveSettings(
                    _settings.copyWith(monitorMode: 'always'),
                  ),
                ),
                ChoiceChip(
                  label: const Text('Charging only'),
                  selected: _settings.monitorMode == 'charging',
                  onSelected: (_) => _saveSettings(
                    _settings.copyWith(monitorMode: 'charging'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          const Divider(color: Color(0x2294A3B8)),
          const SizedBox(height: 4),
          const Text(
            'Refresh interval',
            style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final sec in const [2, 3, 5, 10])
                ChoiceChip(
                  label: Text('${sec}s'),
                  selected: _settings.refreshIntervalSec == sec,
                  onSelected: (_) => _saveSettings(
                    _settings.copyWith(refreshIntervalSec: sec),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Current sensor unit',
            style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final unit in const [
                ('auto', 'Auto'),
                ('ua', 'µA → mA'),
                ('ma', 'mA'),
              ])
                ChoiceChip(
                  label: Text(unit.$2),
                  selected: _settings.unitMode == unit.$1,
                  onSelected: (_) => _saveSettings(
                    _settings.copyWith(unitMode: unit.$1),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Sign polarity (+/-)',
            style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final sign in const [
                ('auto', 'Auto'),
                ('normal', 'Normal'),
                ('inverted', 'Inverted'),
              ])
                ChoiceChip(
                  label: Text(sign.$2),
                  selected: _settings.signMode == sign.$1,
                  onSelected: (_) => _saveSettings(
                    _settings.copyWith(signMode: sign.$1),
                  ),
                ),
            ],
          ),
          if (_snapshot != null) ...[
            const SizedBox(height: 12),
            Text(
              'Raw sensor: ${_snapshot!.rawCurrentNow}  ·  Detected: ${_snapshot!.detectedUnit}',
              style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTipCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF0B1220),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x2238BDF8)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 18, color: Color(0xFF38BDF8)),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Note: Charging speed is measured in mA (and watts W = V × A), '
              'while mAh is total battery capacity. If your phone shows inverted '
              'or tiny/huge readings, switch unit or sign polarity above.',
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF94A3B8),
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
