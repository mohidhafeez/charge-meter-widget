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
    this.chargedTodayMah = 0,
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
  final int chargedTodayMah;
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
      speedLabel: (map['speedLabel'] as String?) ?? 'On Battery',
      healthLabel: (map['healthLabel'] as String?) ?? 'Unknown',
      technology: (map['technology'] as String?) ?? 'Li-ion',
      chargeCounterMah: (map['chargeCounterMah'] as num?)?.toInt(),
      chargedTodayMah: (map['chargedTodayMah'] as num?)?.toInt() ?? 0,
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

  String formatVoltage(String unit) {
    if (unit == 'mV') {
      return '${(voltageVolts * 1000).round()} mV';
    }
    return formattedVolts;
  }

  String get formattedTemp => '${temperatureC.toStringAsFixed(1)} °C';

  String formatTemp(String unit) {
    if (unit == 'F') {
      final f = (temperatureC * 9 / 5) + 32;
      return '${f.toStringAsFixed(1)} °F';
    }
    return formattedTemp;
  }

  String get formattedTime {
    final dt = DateTime.fromMillisecondsSinceEpoch(timestampMs);
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    final s = dt.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  String get widgetHeader =>
      isPlugged ? '${speedLabel.toUpperCase()} · $pluggedType' : statusLabel.toUpperCase();
}

class ChargeSettings {
  const ChargeSettings({
    this.unitMode = 'auto',
    this.signMode = 'auto',
    this.liveMonitorEnabled = true,
    this.monitorMode = 'always',
    this.refreshIntervalSec = 2,
    this.widgetTheme = 'dark',
    this.darkMode = true,
    this.tempUnit = 'C',
    this.voltageUnit = 'V',
  });

  final String unitMode;
  final String signMode;
  final bool liveMonitorEnabled;
  final String monitorMode;
  final int refreshIntervalSec;
  final String widgetTheme;
  final bool darkMode;
  final String tempUnit;
  final String voltageUnit;

  factory ChargeSettings.fromMap(Map<Object?, Object?> map) {
    return ChargeSettings(
      unitMode: (map['unitMode'] as String?) ?? 'auto',
      signMode: (map['signMode'] as String?) ?? 'auto',
      liveMonitorEnabled: (map['liveMonitorEnabled'] as bool?) ?? true,
      monitorMode: (map['monitorMode'] as String?) ?? 'always',
      refreshIntervalSec: (map['refreshIntervalSec'] as num?)?.toInt() ?? 2,
      widgetTheme: (map['widgetTheme'] as String?) ?? 'dark',
      darkMode: (map['darkMode'] as bool?) ?? true,
      tempUnit: (map['tempUnit'] as String?) ?? 'C',
      voltageUnit: (map['voltageUnit'] as String?) ?? 'V',
    );
  }

  Map<String, Object> toMap() => {
        'unitMode': unitMode,
        'signMode': signMode,
        'liveMonitorEnabled': liveMonitorEnabled,
        'monitorMode': monitorMode,
        'refreshIntervalSec': refreshIntervalSec,
        'widgetTheme': widgetTheme,
        'darkMode': darkMode,
        'tempUnit': tempUnit,
        'voltageUnit': voltageUnit,
      };

  ChargeSettings copyWith({
    String? unitMode,
    String? signMode,
    bool? liveMonitorEnabled,
    String? monitorMode,
    int? refreshIntervalSec,
    String? widgetTheme,
    bool? darkMode,
    String? tempUnit,
    String? voltageUnit,
  }) {
    return ChargeSettings(
      unitMode: unitMode ?? this.unitMode,
      signMode: signMode ?? this.signMode,
      liveMonitorEnabled: liveMonitorEnabled ?? this.liveMonitorEnabled,
      monitorMode: monitorMode ?? this.monitorMode,
      refreshIntervalSec: refreshIntervalSec ?? this.refreshIntervalSec,
      widgetTheme: widgetTheme ?? this.widgetTheme,
      darkMode: darkMode ?? this.darkMode,
      tempUnit: tempUnit ?? this.tempUnit,
      voltageUnit: voltageUnit ?? this.voltageUnit,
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

class ChargingSample {
  const ChargingSample({
    required this.timestampMs,
    required this.powerWatts,
    required this.currentMa,
    required this.levelPercent,
    required this.isCharging,
  });

  final int timestampMs;
  final double powerWatts;
  final double currentMa;
  final int levelPercent;
  final bool isCharging;

  factory ChargingSample.fromMap(Map<Object?, Object?> map) {
    return ChargingSample(
      timestampMs: (map['timestampMs'] as num?)?.toInt() ?? 0,
      powerWatts: (map['powerWatts'] as num?)?.toDouble() ?? 0.0,
      currentMa: (map['currentMa'] as num?)?.toDouble() ?? 0.0,
      levelPercent: (map['levelPercent'] as num?)?.toInt() ?? 0,
      isCharging: (map['isCharging'] as bool?) ?? false,
    );
  }
}

class ChargingSession {
  const ChargingSession({
    required this.startMs,
    required this.endMs,
    required this.startPercent,
    required this.endPercent,
    required this.avgWatts,
    required this.maxWatts,
    required this.mahAdded,
    required this.speedLabel,
    this.isActive = false,
  });

  final int startMs;
  final int endMs;
  final int startPercent;
  final int endPercent;
  final double avgWatts;
  final double maxWatts;
  final double mahAdded;
  final String speedLabel;
  final bool isActive;

  Duration get duration =>
      Duration(milliseconds: (endMs - startMs).clamp(0, 86400000 * 7));

  factory ChargingSession.fromMap(Map<Object?, Object?> map) {
    return ChargingSession(
      startMs: (map['startMs'] as num?)?.toInt() ?? 0,
      endMs: (map['endMs'] as num?)?.toInt() ?? 0,
      startPercent: (map['startPercent'] as num?)?.toInt() ?? 0,
      endPercent: (map['endPercent'] as num?)?.toInt() ?? 0,
      avgWatts: (map['avgWatts'] as num?)?.toDouble() ?? 0.0,
      maxWatts: (map['maxWatts'] as num?)?.toDouble() ?? 0.0,
      mahAdded: (map['mahAdded'] as num?)?.toDouble() ?? 0.0,
      speedLabel: (map['speedLabel'] as String?) ?? 'Charging',
      isActive: (map['isActive'] as bool?) ?? false,
    );
  }
}

class BatteryHistory {
  const BatteryHistory({
    this.samples = const [],
    this.sessions = const [],
    this.chargedTodayMah = 0,
  });

  final List<ChargingSample> samples;
  final List<ChargingSession> sessions;
  final int chargedTodayMah;

  factory BatteryHistory.fromMap(Map<Object?, Object?> map) {
    final rawSamples = (map['samples'] as List?) ?? const [];
    final rawSessions = (map['sessions'] as List?) ?? const [];
    return BatteryHistory(
      samples: rawSamples
          .whereType<Map<Object?, Object?>>()
          .map(ChargingSample.fromMap)
          .toList(),
      sessions: rawSessions
          .whereType<Map<Object?, Object?>>()
          .map(ChargingSession.fromMap)
          .toList(),
      chargedTodayMah: (map['chargedTodayMah'] as num?)?.toInt() ?? 0,
    );
  }
}

class AppInfo {
  const AppInfo({
    this.versionName = '1.1.0',
    this.versionCode = 5,
    this.packageName = 'dev.mohidhafeez.charge_meter',
  });

  final String versionName;
  final int versionCode;
  final String packageName;

  factory AppInfo.fromMap(Map<Object?, Object?> map) {
    return AppInfo(
      versionName: (map['versionName'] as String?) ?? '1.1.0',
      versionCode: (map['versionCode'] as num?)?.toInt() ?? 5,
      packageName:
          (map['packageName'] as String?) ?? 'dev.mohidhafeez.charge_meter',
    );
  }
}
