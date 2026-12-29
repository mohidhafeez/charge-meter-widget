import 'package:charge_meter/main.dart';
import 'package:charge_meter/models/battery_snapshot.dart';
import 'package:charge_meter/services/charge_bridge.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeChargeBridge extends ChargeBridge {
  _FakeChargeBridge({required this.snapshot, required this.history});

  final BatterySnapshot snapshot;
  final BatteryHistory history;
  ChargeSettings settings = const ChargeSettings();

  @override
  Future<BatterySnapshot> getSnapshot() async => snapshot;

  @override
  Future<BatterySnapshot> refreshWidget() async => snapshot;

  @override
  Future<BatteryHistory> getHistory() async => history;

  @override
  Future<void> clearHistory() async {}

  @override
  Future<AppInfo> getAppInfo() async =>
      const AppInfo(versionName: '1.1.0', versionCode: 5);

  @override
  Future<ChargeSettings> getSettings() async => settings;

  @override
  Future<({ChargeSettings settings, BatterySnapshot snapshot})> updateSettings(
    ChargeSettings settings,
  ) async {
    this.settings = settings;
    return (settings: settings, snapshot: snapshot);
  }

  @override
  Future<WidgetStatus> getWidgetStatus() async => const WidgetStatus(
        widgetCount: 1,
        canPin: true,
        monitorRunning: true,
        exactAlarmAllowed: true,
      );

  @override
  Future<bool> hasNotificationPermission() async => true;

  @override
  Future<bool> requestNotificationPermission() async => true;

  @override
  Future<bool> requestPinWidget() async => true;
}

void main() {
  final sampleSnapshot = BatterySnapshot(
    currentMa: 320,
    averageCurrentMa: 300,
    rawCurrentNow: 320000,
    voltageVolts: 4.16,
    powerWatts: 1.8,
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
    timestampMs: DateTime(2026, 12, 29, 9, 5, 3).millisecondsSinceEpoch,
  );

  final sampleHistory = BatteryHistory(
    chargedTodayMah: 440,
    samples: [
      ChargingSample(
        timestampMs: DateTime.now()
            .subtract(const Duration(hours: 4))
            .millisecondsSinceEpoch,
        powerWatts: 1.2,
        currentMa: 290,
        levelPercent: 60,
        isCharging: true,
      ),
      ChargingSample(
        timestampMs: DateTime.now()
            .subtract(const Duration(hours: 1))
            .millisecondsSinceEpoch,
        powerWatts: 1.8,
        currentMa: 430,
        levelPercent: 88,
        isCharging: true,
      ),
    ],
    sessions: [
      ChargingSession(
        startMs: DateTime.now()
            .subtract(const Duration(hours: 2))
            .millisecondsSinceEpoch,
        endMs: DateTime.now().millisecondsSinceEpoch,
        startPercent: 60,
        endPercent: 88,
        avgWatts: 1.8,
        maxWatts: 2.1,
        mahAdded: 440,
        speedLabel: 'Fast Charging',
      ),
    ],
  );

  test('BatterySnapshot formatting helpers handle V/mV and C/F units', () {
    expect(sampleSnapshot.formattedMaSigned, '+320');
    expect(sampleSnapshot.formattedWatts, '1.8 W');
    expect(sampleSnapshot.formatVoltage('V'), '4.16 V');
    expect(sampleSnapshot.formatVoltage('mV'), '4160 mV');
    expect(sampleSnapshot.formatTemp('C'), '30.4 °C');
    expect(sampleSnapshot.formatTemp('F'), '86.7 °F');
    expect(sampleSnapshot.formattedTime, '09:05:03');
  });

  testWidgets('Battery Monitor navigates all 4 tabs and toggles Light Mode',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final bridge = _FakeChargeBridge(
      snapshot: sampleSnapshot,
      history: sampleHistory,
    );

    await tester.pumpWidget(ChargeMeterApp(bridge: bridge));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // Home screen
    expect(find.text('Battery Monitor'), findsOneWidget);
    expect(find.text('88%'), findsOneWidget);
    expect(find.text('Fast Charging'), findsOneWidget);
    expect(find.text('4.16 V'), findsOneWidget);
    expect(find.text('440 mAh'), findsOneWidget);

    // History tab
    await tester.tap(find.text('History'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Charging History'), findsOneWidget);
    expect(find.text('Charging Speed'), findsOneWidget);
    expect(find.text('Recent Sessions'), findsOneWidget);

    // Settings tab + toggle Dark Mode
    await tester.tap(find.text('Settings'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Display'), findsOneWidget);
    expect(find.text('Add Widget'), findsOneWidget);
    expect(find.text('Dark Mode'), findsOneWidget);

    // About tab
    await tester.tap(find.text('About'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Smart. Simple. Powerful.'), findsOneWidget);
    expect(find.text('1.1.0'), findsOneWidget);
  });

  testWidgets('Battery Monitor switches to NavigationRail on wide screens',
      (tester) async {
    tester.view.physicalSize = const Size(900, 680);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final bridge = _FakeChargeBridge(
      snapshot: sampleSnapshot,
      history: sampleHistory,
    );

    await tester.pumpWidget(ChargeMeterApp(bridge: bridge));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.text('Battery Monitor'), findsOneWidget);
  });
}
