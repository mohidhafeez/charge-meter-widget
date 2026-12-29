import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'models/battery_snapshot.dart';
import 'screens/about_screen.dart';
import 'screens/history_screen.dart';
import 'screens/home_screen.dart';
import 'screens/settings_screen.dart';
import 'services/charge_bridge.dart';
import 'theme/app_palette.dart';
import 'widgets/widget_preview_card.dart';

void main() {
  runApp(const ChargeMeterApp());
}

class ChargeMeterApp extends StatefulWidget {
  const ChargeMeterApp({super.key, this.bridge});

  final ChargeBridge? bridge;

  @override
  State<ChargeMeterApp> createState() => _ChargeMeterAppState();
}

class _ChargeMeterAppState extends State<ChargeMeterApp>
    with WidgetsBindingObserver {
  late final ChargeBridge _bridge = widget.bridge ?? ChargeBridge();

  int _tabIndex = 0;
  BatterySnapshot? _snapshot;
  BatteryHistory _history = const BatteryHistory();
  AppInfo _appInfo = const AppInfo();
  ChargeSettings _settings = const ChargeSettings();
  WidgetStatus _widgetStatus = const WidgetStatus(widgetCount: 0, canPin: false);
  bool _hasNotifPermission = true;
  bool _loading = true;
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
        _bridge.getSettings(),
        _bridge.getSnapshot(),
        _bridge.getWidgetStatus(),
        _bridge.hasNotificationPermission(),
        _bridge.getHistory(),
        _bridge.getAppInfo(),
      ]);
      if (!mounted) return;
      setState(() {
        _settings = results[0] as ChargeSettings;
        _snapshot = results[1] as BatterySnapshot;
        _widgetStatus = results[2] as WidgetStatus;
        _hasNotifPermission = results[3] as bool;
        _history = results[4] as BatteryHistory;
        _appInfo = results[5] as AppInfo;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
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

  Future<void> _refreshAll({bool syncWidget = true}) async {
    try {
      final snap = syncWidget
          ? await _bridge.refreshWidget()
          : await _bridge.getSnapshot();
      final ws = await _bridge.getWidgetStatus();
      final hasPerm = await _bridge.hasNotificationPermission();
      final hist = await _bridge.getHistory();
      if (!mounted) return;
      setState(() {
        _snapshot = snap;
        _widgetStatus = ws;
        _hasNotifPermission = hasPerm;
        _history = hist;
      });
    } catch (_) {
      // Ignore transient polling errors
    }
  }

  Future<void> _saveSettings(ChargeSettings next) async {
    setState(() => _settings = next);
    _restartPolling();
    try {
      final result = await _bridge.updateSettings(next);
      final ws = await _bridge.getWidgetStatus();
      if (!mounted) return;
      setState(() {
        _settings = result.settings;
        _snapshot = result.snapshot;
        _widgetStatus = ws;
      });
    } catch (_) {}
  }

  Future<void> _toggleLiveMonitor(bool enabled) async {
    if (enabled && !_hasNotifPermission) {
      await _requestNotifications();
    }
    await _saveSettings(_settings.copyWith(liveMonitorEnabled: enabled));
  }

  Future<void> _requestNotifications() async {
    try {
      final granted = await _bridge.requestNotificationPermission();
      if (!mounted) return;
      setState(() => _hasNotifPermission = granted);
      await _refreshAll(syncWidget: true);
    } catch (_) {}
  }

  Future<void> _requestBatteryUnrestricted() async {
    try {
      await _bridge.requestIgnoreBatteryOptimization();
    } catch (_) {}
  }

  Future<void> _requestExactAlarms() async {
    try {
      await _bridge.requestExactAlarmPermission();
    } catch (_) {}
  }

  Future<void> _clearHistory() async {
    try {
      await _bridge.clearHistory();
      await _refreshAll(syncWidget: false);
    } catch (_) {}
  }

  Future<void> _pinWidget(BuildContext sheetContext) async {
    if (_settings.liveMonitorEnabled && !_hasNotifPermission) {
      await _requestNotifications();
    }
    var requested = false;
    try {
      requested = await _bridge.requestPinWidget();
    } catch (_) {}
    if (!sheetContext.mounted) return;
    ScaffoldMessenger.of(sheetContext).showSnackBar(
      SnackBar(
        content: Text(
          requested
              ? 'Confirm adding Battery Monitor on your home screen.'
              : 'Long-press your home screen → Widgets → Battery Monitor.',
        ),
      ),
    );
  }

  void _openWidgetSheet(BuildContext navContext) {
    var previewSize = PreviewWidgetSize.standard;
    showModalBottomSheet<void>(
      context: navContext,
      isScrollControlled: true,
      backgroundColor: AppPalette.of(_settings.darkMode).card,
      showDragHandle: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final p = AppPalette.of(_settings.darkMode);
            final snap = _snapshot ??
                BatterySnapshot(
                  currentMa: 1850,
                  averageCurrentMa: 1750,
                  rawCurrentNow: 1850000,
                  voltageVolts: 4.16,
                  powerWatts: 7.7,
                  temperatureC: 30.4,
                  levelPercent: 88,
                  isCharging: true,
                  isPlugged: true,
                  isFull: false,
                  pluggedType: 'AC',
                  statusLabel: 'Charging',
                  speedLabel: 'Fast Charging',
                  healthLabel: 'Good',
                  technology: 'Li-ion',
                  chargeCounterMah: 440,
                  chargedTodayMah: 440,
                  detectedUnit: 'µA → mA',
                  timestampMs: DateTime.now().millisecondsSinceEpoch,
                );
            final accent = snap.isCharging ? p.primary : p.danger;

            return SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Home Screen Widget',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: p.text,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: p.pillBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            _widgetStatus.widgetCount > 0
                                ? '${_widgetStatus.widgetCount} active'
                                : 'Resizable',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: p.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Resize directly on your home screen for Compact (2×1), Standard (3×1), or Large (4×2).',
                      style: TextStyle(fontSize: 12, color: p.textMuted),
                    ),
                    const SizedBox(height: 14),
                    Center(
                      child: WidgetPreviewCard(
                        snapshot: snap,
                        widgetTheme: _settings.widgetTheme,
                        tempUnit: _settings.tempUnit,
                        voltageUnit: _settings.voltageUnit,
                        accentColor: accent,
                        previewSize: previewSize,
                        onTapRefresh: () => _refreshAll(syncWidget: true),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        for (final item in const [
                          (PreviewWidgetSize.compact, 'Compact'),
                          (PreviewWidgetSize.standard, 'Standard'),
                          (PreviewWidgetSize.large, 'Large'),
                        ])
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 3),
                              child: ChoiceChip(
                                label: Center(child: Text(item.$2)),
                                selected: previewSize == item.$1,
                                onSelected: (_) => setSheetState(
                                  () => previewSize = item.$1,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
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
                                onSelected: (_) async {
                                  await _saveSettings(
                                    _settings.copyWith(widgetTheme: theme.$1),
                                  );
                                  setSheetState(() {});
                                },
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => _pinWidget(ctx),
                            icon: const Icon(
                                Icons.add_to_home_screen_rounded,
                                size: 18),
                            label: const Text('Add Widget'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        OutlinedButton.icon(
                          onPressed: () async {
                            await _refreshAll(syncWidget: true);
                            setSheetState(() {});
                          },
                          icon: const Icon(Icons.sync_rounded, size: 18),
                          label: const Text('Sync'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(_settings.darkMode);
    final theme = ThemeData(
      brightness: palette.isDark ? Brightness.dark : Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: palette.primary,
        brightness: palette.isDark ? Brightness.dark : Brightness.light,
        surface: palette.card,
      ),
      scaffoldBackgroundColor: palette.bg,
      useMaterial3: true,
    );

    return MaterialApp(
      title: 'Battery Monitor',
      debugShowCheckedModeBanner: false,
      theme: theme,
      home: Builder(
        builder: (navContext) {
          if (_loading) {
            return Scaffold(
              backgroundColor: palette.bg,
              body: Center(
                child: CircularProgressIndicator(color: palette.primary),
              ),
            );
          }

          final screens = [
            HomeScreen(
              snapshot: _snapshot,
              settings: _settings,
              palette: palette,
              chargedTodayMah: _history.chargedTodayMah,
              onRefresh: () => _refreshAll(syncWidget: true),
              onOpenSettings: () => setState(() => _tabIndex = 2),
              onOpenWidgetSheet: () => _openWidgetSheet(navContext),
            ),
            HistoryScreen(
              history: _history,
              palette: palette,
              onRefresh: () => _refreshAll(syncWidget: false),
              onClearHistory: _clearHistory,
            ),
            SettingsScreen(
              appInfo: _appInfo,
              snapshot: _snapshot,
              settings: _settings,
              widgetStatus: _widgetStatus,
              hasNotifPermission: _hasNotifPermission,
              palette: palette,
              onSaveSettings: _saveSettings,
              onOpenWidgetSheet: () => _openWidgetSheet(navContext),
              onToggleLiveMonitor: _toggleLiveMonitor,
              onRequestNotifications: _requestNotifications,
              onRequestBatteryUnrestricted: _requestBatteryUnrestricted,
              onRequestExactAlarms: _requestExactAlarms,
              onSyncWidget: () => _refreshAll(syncWidget: true),
              onOpenAbout: () => setState(() => _tabIndex = 3),
            ),
            AboutScreen(
              appInfo: _appInfo,
              palette: palette,
            ),
          ];

          return LayoutBuilder(
            builder: (context, constraints) {
              final useRail = constraints.maxWidth >= 720;
              if (useRail) {
                return Scaffold(
                  backgroundColor: palette.bg,
                  body: Row(
                    children: [
                      NavigationRail(
                        backgroundColor: palette.navBg,
                        selectedIndex: _tabIndex,
                        onDestinationSelected: (i) =>
                            setState(() => _tabIndex = i),
                        labelType: NavigationRailLabelType.all,
                        indicatorColor: palette.pillBg,
                        selectedIconTheme:
                            IconThemeData(color: palette.primary),
                        selectedLabelTextStyle: TextStyle(
                          color: palette.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                        unselectedIconTheme:
                            IconThemeData(color: palette.textMuted),
                        unselectedLabelTextStyle: TextStyle(
                          color: palette.textMuted,
                          fontSize: 12,
                        ),
                        destinations: const [
                          NavigationRailDestination(
                            icon: Icon(Icons.home_outlined),
                            selectedIcon: Icon(Icons.home_rounded),
                            label: Text('Home'),
                          ),
                          NavigationRailDestination(
                            icon: Icon(Icons.bar_chart_outlined),
                            selectedIcon: Icon(Icons.bar_chart_rounded),
                            label: Text('History'),
                          ),
                          NavigationRailDestination(
                            icon: Icon(Icons.settings_outlined),
                            selectedIcon: Icon(Icons.settings_rounded),
                            label: Text('Settings'),
                          ),
                          NavigationRailDestination(
                            icon: Icon(Icons.info_outline_rounded),
                            selectedIcon: Icon(Icons.info_rounded),
                            label: Text('About'),
                          ),
                        ],
                      ),
                      VerticalDivider(width: 1, color: palette.border),
                      Expanded(
                        child: IndexedStack(
                          index: _tabIndex,
                          children: screens,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return Scaffold(
                backgroundColor: palette.bg,
                body: IndexedStack(index: _tabIndex, children: screens),
                bottomNavigationBar: _EmeraldBottomBar(
                  palette: palette,
                  selectedIndex: _tabIndex,
                  onSelect: (i) => setState(() => _tabIndex = i),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _EmeraldBottomBar extends StatelessWidget {
  const _EmeraldBottomBar({
    required this.palette,
    required this.selectedIndex,
    required this.onSelect,
  });

  final AppPalette palette;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.home_rounded, Icons.home_outlined, 'Home'),
      (Icons.bar_chart_rounded, Icons.bar_chart_outlined, 'History'),
      (Icons.settings_rounded, Icons.settings_outlined, 'Settings'),
      (Icons.info_rounded, Icons.info_outline_rounded, 'About'),
    ];

    return Container(
      decoration: BoxDecoration(
        color: palette.navBg,
        border: Border(top: BorderSide(color: palette.border, width: 0.8)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () => onSelect(i),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          selectedIndex == i ? items[i].$1 : items[i].$2,
                          size: 22,
                          color: selectedIndex == i
                              ? palette.primary
                              : palette.textMuted,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          items[i].$3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: selectedIndex == i
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: selectedIndex == i
                                ? palette.primary
                                : palette.textMuted,
                          ),
                        ),
                        const SizedBox(height: 3),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: selectedIndex == i ? 24 : 0,
                          height: 2.5,
                          decoration: BoxDecoration(
                            color: palette.primary,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ],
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
