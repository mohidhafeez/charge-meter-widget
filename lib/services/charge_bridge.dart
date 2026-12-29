import 'package:flutter/services.dart';

import '../models/battery_snapshot.dart';

class ChargeBridge {
  static const MethodChannel _channel =
      MethodChannel('dev.mohidhafeez.charge_meter/battery');

  Future<BatterySnapshot> getSnapshot() async {
    final map = await _channel.invokeMapMethod<Object?, Object?>('getSnapshot');
    return BatterySnapshot.fromMap(map ?? const {});
  }

  Future<BatterySnapshot> refreshWidget() async {
    final map =
        await _channel.invokeMapMethod<Object?, Object?>('refreshWidget');
    return BatterySnapshot.fromMap(map ?? const {});
  }

  Future<BatteryHistory> getHistory() async {
    final map = await _channel.invokeMapMethod<Object?, Object?>('getHistory');
    return BatteryHistory.fromMap(map ?? const {});
  }

  Future<void> clearHistory() async {
    await _channel.invokeMethod<bool>('clearHistory');
  }

  Future<AppInfo> getAppInfo() async {
    final map = await _channel.invokeMapMethod<Object?, Object?>('getAppInfo');
    return AppInfo.fromMap(map ?? const {});
  }

  Future<ChargeSettings> getSettings() async {
    final map = await _channel.invokeMapMethod<Object?, Object?>('getSettings');
    return ChargeSettings.fromMap(map ?? const {});
  }

  Future<({ChargeSettings settings, BatterySnapshot snapshot})> updateSettings(
    ChargeSettings settings,
  ) async {
    final result = await _channel.invokeMapMethod<Object?, Object?>(
      'updateSettings',
      settings.toMap(),
    );
    final updatedSettings = result?['settings'] as Map<Object?, Object?>?;
    final updatedSnapshot = result?['snapshot'] as Map<Object?, Object?>?;
    return (
      settings: ChargeSettings.fromMap(updatedSettings ?? settings.toMap()),
      snapshot: BatterySnapshot.fromMap(updatedSnapshot ?? const {}),
    );
  }

  Future<WidgetStatus> getWidgetStatus() async {
    final map =
        await _channel.invokeMapMethod<Object?, Object?>('getWidgetStatus');
    return WidgetStatus.fromMap(map ?? const {});
  }

  Future<bool> requestPinWidget() async {
    final ok = await _channel.invokeMethod<bool>('requestPinWidget');
    return ok ?? false;
  }

  Future<bool> hasNotificationPermission() async {
    final ok = await _channel.invokeMethod<bool>('hasNotificationPermission');
    return ok ?? false;
  }

  Future<bool> requestNotificationPermission() async {
    final ok =
        await _channel.invokeMethod<bool>('requestNotificationPermission');
    return ok ?? false;
  }

  Future<void> requestIgnoreBatteryOptimization() async {
    await _channel.invokeMethod<bool>('requestIgnoreBatteryOptimization');
  }

  Future<void> requestExactAlarmPermission() async {
    await _channel.invokeMethod<bool>('requestExactAlarmPermission');
  }
}
