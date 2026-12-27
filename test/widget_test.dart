import 'package:charge_meter/main.dart';
import 'package:charge_meter/models/battery_snapshot.dart';
import 'package:charge_meter/services/charge_bridge.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeChargeBridge extends ChargeBridge {
  _FakeChargeBridge({required this.snapshot});

  final BatterySnapshot snapshot;
  ChargeSettings settings = const ChargeSettings();

  @override
  Future<BatterySnapshot> getSnapshot() async => snapshot;

  @override
  Future<BatterySnapshot> refreshWidget() async => snapshot;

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
      );

  @override
  Future<bool> hasNotificationPermission() async => true;

  @override
  Future<bool> requestNotificationPermission() async => true;

  @override
  Future<bool> requestPinWidget() async => true;
}

void main() {
  test('BatterySnapshot formatting helpers produce expected strings', () {
    final snapshot = BatterySnapshot(
      currentMa: 2450.4,
      averageCurrentMa: 2300.0,
      rawCurrentNow: 2450400,
      voltageVolts: 4.42,
      powerWatts: 10.83,
      temperatureC: 34.2,
      levelPercent: 78,
      isCharging: true,
      isPlugged: true,
      isFull: false,
      pluggedType: 'AC',
      statusLabel: 'Charging',
      speedLabel: 'NORMAL',
      healthLabel: 'Good',
      technology: 'Li-ion',
      chargeCounterMah: 3800,
      detectedUnit: 'µA → mA',
      timestampMs: DateTime(2026, 12, 27, 9, 5, 3).millisecondsSinceEpoch,
    );

    expect(snapshot.formattedMaSigned, '+2450');
    expect(snapshot.formattedWatts, '10.8 W');
    expect(snapshot.formattedVolts, '4.42 V');
    expect(snapshot.formattedTemp, '34.2 °C');
    expect(snapshot.formattedTime, '09:05:03');
    expect(snapshot.widgetHeader, 'NORMAL · AC');
  });

  testWidgets('ChargeDashboardPage renders live charging reading',
      (tester) async {
    final fakeBridge = _FakeChargeBridge(
      snapshot: BatterySnapshot(
        currentMa: 2800,
        averageCurrentMa: 2700,
        rawCurrentNow: 2800000,
        voltageVolts: 4.45,
        powerWatts: 12.46,
        temperatureC: 35.0,
        levelPercent: 64,
        isCharging: true,
        isPlugged: true,
        isFull: false,
        pluggedType: 'AC',
        statusLabel: 'Charging',
        speedLabel: 'NORMAL',
        healthLabel: 'Good',
        technology: 'Li-ion',
        chargeCounterMah: 3200,
        detectedUnit: 'µA → mA',
        timestampMs: DateTime(2026, 12, 27, 17, 30, 0).millisecondsSinceEpoch,
      ),
    );

    await tester.pumpWidget(ChargeMeterApp(bridge: fakeBridge));
    await tester.pumpAndSettle();

    expect(find.text('ChargeMeter'), findsOneWidget);
    expect(find.text('+2800'), findsWidgets);
    expect(find.text('12.5 W'), findsWidgets);
    expect(find.text('64%'), findsWidgets);

    await tester.scrollUntilVisible(
      find.text('Home Screen Widget'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Home Screen Widget'), findsOneWidget);
    expect(find.text('Add Widget'), findsOneWidget);
  });
}
