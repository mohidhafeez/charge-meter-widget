class BatterySnapshot {
  const BatterySnapshot({
    required this.currentMa,
    required this.averageCurrentMa,
    required this.rawCurrentNow,
    required this.voltageVolts,
    required this.powerWatts,
    required this.temperatureC,
    required this.levelPercent,
    required this.isCharging,
    required this.isPlugged,
    required this.isFull,
    required this.pluggedType,
    required this.statusLabel,
    required this.speedLabel,
    required this.healthLabel,
    required this.technology,
    required this.chargeCounterMah,
    required this.detectedUnit,
    required this.timestampMs,
  });

  final double currentMa;
  final double averageCurrentMa;
  final int rawCurrentNow;
  final double voltageVolts;
  final double powerWatts;
  final double temperatureC;
  final int levelPercent;
  final bool isCharging;
  final bool isPlugged;
  final bool isFull;
  final String pluggedType;
  final String statusLabel;
  final String speedLabel;
  final String healthLabel;
  final String technology;
  final int? chargeCounterMah;
  final String detectedUnit;
  final int timestampMs;

  factory BatterySnapshot.fromMap(Map<Object?, Object?> map) {
    return BatterySnapshot(
      currentMa: (map['currentMa'] as num?)?.toDouble() ?? 0.0,
      averageCurrentMa: (map['averageCurrentMa'] as num?)?.toDouble() ?? 0.0,
      rawCurrentNow: (map['rawCurrentNow'] as num?)?.toInt() ?? 0,
      voltageVolts: (map['voltageVolts'] as num?)?.toDouble() ?? 0.0,
      powerWatts: (map['powerWatts'] as num?)?.toDouble() ?? 0.0,
      temperatureC: (map['temperatureC'] as num?)?.toDouble() ?? 0.0,
      levelPercent: (map['levelPercent'] as num?)?.toInt() ?? 0,
      isCharging: (map['isCharging'] as bool?) ?? false,
      isPlugged: (map['isPlugged'] as bool?) ?? false,
      isFull: (map['isFull'] as bool?) ?? false,
      pluggedType: (map['pluggedType'] as String?) ?? 'Battery',
      statusLabel: (map['statusLabel'] as String?) ?? 'Unknown',
      speedLabel: (map['speedLabel'] as String?) ?? 'ON BATTERY',
      healthLabel: (map['healthLabel'] as String?) ?? 'Unknown',
      technology: (map['technology'] as String?) ?? 'Li-ion',
      chargeCounterMah: (map['chargeCounterMah'] as num?)?.toInt(),
      detectedUnit: (map['detectedUnit'] as String?) ?? 'mA',
      timestampMs: (map['timestampMs'] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch,
    );
  }

  String get formattedMaSigned {
    final rounded = currentMa.round();
    if (rounded > 0) return '+$rounded';
    return '$rounded';
  }

  String get formattedWatts => '${powerWatts.abs().toStringAsFixed(1)} W';

  String get formattedVolts => '${voltageVolts.toStringAsFixed(2)} V';

  String get formattedTemp => '${temperatureC.toStringAsFixed(1)} °C';

  String get formattedTime {
    final dt = DateTime.fromMillisecondsSinceEpoch(timestampMs);
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    final s = dt.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  String get widgetHeader =>
      isPlugged ? '$speedLabel · $pluggedType' : statusLabel.toUpperCase();
}

class ChargeSettings {
  const ChargeSettings({
    this.unitMode = 'auto',
    this.signMode = 'auto',
    this.liveMonitorEnabled = true,
    this.monitorMode = 'always',
    this.refreshIntervalSec = 2,
    this.widgetTheme = 'dark',
  });

  final String unitMode;
  final String signMode;
  final bool liveMonitorEnabled;
  final String monitorMode;
  final int refreshIntervalSec;
  final String widgetTheme;

  factory ChargeSettings.fromMap(Map<Object?, Object?> map) {
    return ChargeSettings(
      unitMode: (map['unitMode'] as String?) ?? 'auto',
      signMode: (map['signMode'] as String?) ?? 'auto',
      liveMonitorEnabled: (map['liveMonitorEnabled'] as bool?) ?? true,
      monitorMode: (map['monitorMode'] as String?) ?? 'always',
      refreshIntervalSec: (map['refreshIntervalSec'] as num?)?.toInt() ?? 2,
      widgetTheme: (map['widgetTheme'] as String?) ?? 'dark',
    );
  }

  Map<String, Object> toMap() => {
        'unitMode': unitMode,
        'signMode': signMode,
        'liveMonitorEnabled': liveMonitorEnabled,
        'monitorMode': monitorMode,
        'refreshIntervalSec': refreshIntervalSec,
        'widgetTheme': widgetTheme,
      };

  ChargeSettings copyWith({
    String? unitMode,
    String? signMode,
    bool? liveMonitorEnabled,
    String? monitorMode,
    int? refreshIntervalSec,
    String? widgetTheme,
  }) {
    return ChargeSettings(
      unitMode: unitMode ?? this.unitMode,
      signMode: signMode ?? this.signMode,
      liveMonitorEnabled: liveMonitorEnabled ?? this.liveMonitorEnabled,
      monitorMode: monitorMode ?? this.monitorMode,
      refreshIntervalSec: refreshIntervalSec ?? this.refreshIntervalSec,
      widgetTheme: widgetTheme ?? this.widgetTheme,
    );
  }
}

class WidgetStatus {
  const WidgetStatus({
    required this.widgetCount,
    required this.canPin,
    this.monitorRunning = false,
    this.batteryOptimized = false,
    this.exactAlarmAllowed = true,
    this.lastServiceError,
  });

  final int widgetCount;
  final bool canPin;
  final bool monitorRunning;
  final bool batteryOptimized;
  final bool exactAlarmAllowed;
  final String? lastServiceError;

  factory WidgetStatus.fromMap(Map<Object?, Object?> map) {
    return WidgetStatus(
      widgetCount: (map['widgetCount'] as num?)?.toInt() ?? 0,
      canPin: (map['canPin'] as bool?) ?? false,
      monitorRunning: (map['monitorRunning'] as bool?) ?? false,
      batteryOptimized: (map['batteryOptimized'] as bool?) ?? false,
      exactAlarmAllowed: (map['exactAlarmAllowed'] as bool?) ?? true,
      lastServiceError: map['lastServiceError'] as String?,
    );
  }
}
