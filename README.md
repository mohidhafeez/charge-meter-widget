# ChargeMeter — Flutter Android Charging Current Widget

A clean **Flutter + Native Android** app with a resizable home screen widget that shows how fast your phone is charging in **mA** (milliamperes) and **W** (watts), plus voltage, battery percentage, temperature, and charging source (`AC` / `USB` / `Wireless`).

> **Quick note (mA vs mAh):** Charging *speed* (current) is measured in **mA** (and power in **W** = V × A), while **mAh** is battery *capacity*. ChargeMeter shows live **mA** and **W** on your home screen, and displays the battery's `Charge Counter` (mAh) inside the app.

## Features

- **Native Android Home Screen Widget (`AppWidgetProvider` + `RemoteViews`)**
  - Shows live **mA** (color-coded by charging speed), **W**, **%**, **voltage**, **temperature**, **charging type**, and last-updated timestamp.
  - Works even when the Flutter app is closed.
  - **Tap-to-refresh** icon directly on the widget; tapping the widget body opens the app.
  - 3 widget themes: **Dark**, **Glass**, and **Light**.
  - Resizable (`3×1` default, resizable horizontally and vertically).
- **Optional Live Charging Monitor (Foreground Service)**
  - Automatically updates the widget every 2s / 3s / 5s / 10s **only while plugged in**.
  - Automatically stops when unplugged to save battery.
  - Includes a **Stop** button right in the notification.
- **Smart Phone Compatibility & Calibration**
  - Android OEMs inconsistently report `BATTERY_PROPERTY_CURRENT_NOW` in **µA** vs **mA** and sometimes invert `+/-`.
  - Auto-detects units and polarity, with manual overrides (**Auto / µA → mA / mA** and **Auto / Normal / Inverted**) in Settings.
- **Flutter Dashboard**
  - Live mA & W hero gauge with speed badge (`SUPER FAST`, `FAST CHARGE`, `NORMAL`, `SLOW`, `FULL`, `ON BATTERY`).
  - Live sparkline chart (Min / Avg / Peak) of recent readings.
  - Voltage, Temperature, Charge Counter (`mAh`), Health & Battery Technology cards.
  - Live widget preview and one-tap **Add Widget** pinning button (`requestPinAppWidget`).

## Project Structure

```text
lib/
  main.dart                       # Dashboard UI, sparkline, widget preview & settings
  models/battery_snapshot.dart    # BatterySnapshot, ChargeSettings, WidgetStatus models
  services/charge_bridge.dart     # MethodChannel bridge to native Android
  widgets/
    current_sparkline.dart        # CustomPainter live current chart
    widget_preview_card.dart      # In-app preview matching native widget layout

android/app/src/main/
  kotlin/dev/mohidhafeez/charge_meter/
    MainActivity.kt               # MethodChannel host & notification permission handler
    BatteryStatsReader.kt         # BatteryManager reader with µA/mA & sign normalization
    ChargePrefs.kt                # SharedPreferences settings store
    ChargeWidgetProvider.kt       # Native AppWidgetProvider + pin helper
    ChargeMonitorService.kt       # Foreground service active only while charging
    PowerEventReceiver.kt         # Power connect/disconnect & boot receiver
  res/
    layout/widget_charge_meter.xml
    xml/charge_widget_info.xml
    drawable/                     # Dark/Glass/Light backgrounds, icons, progress bar
```

## Build & Install

Requires Flutter (`>= 3.x`) and Android SDK.

```bash
flutter pub get
flutter test
flutter build apk --release
```

Install the generated APK on your phone:

```bash
adb install build/app/outputs/flutter-apk/app-release.apk
```

## Add the Widget to Your Home Screen

1. Open **ChargeMeter** and tap **Add Widget** (or long-press your home screen → **Widgets** → **ChargeMeter (mA / W)**).
2. Choose **Dark**, **Glass**, or **Light** theme and your preferred refresh interval inside the app.
3. Plug in your charger to watch live charging current (`+mA`) and wattage (`W`).

### Notes for Xiaomi / Redmi / POCO / Oppo / Vivo / Samsung
- If live updates stop while charging, allow ChargeMeter to run without battery optimization / enable **Autostart** in your phone's settings.
- If readings look inverted or off by 1000×, switch **Current sensor unit** or **Sign polarity** in **Settings & Calibration**.
