# Apex Blade Superbike TFT (`apex_blade_tft`)

Clean, sensor-driven motorbike TFT cockpit and **Bike Maintenance Dashboard** for Android (`com.ibtipoint.apexblade`), built with Flutter and GitHub Actions.

## What's New in v4
- **Fixed Sprint Badge Corners:** Replaced clipped polygon corners with a clean `RoundedRectangleBorder` inside a skewed transform so all 4 border corners render intact in both **AMOLED Night** and **Daylight High-Contrast** themes.
- **Zero Demo Data:** Starts cleanly at `0` speed, `0.0` trip, `0 km` ODO, `—` altitude, and `WAITING FOR GPS`. Real telemetry comes exclusively from live GPS and IMU sensors.
- **Bike Maintenance Dashboard (`lib/screens/maintenance_screen.dart`):**
  - Editable **Bike Model** and **Current Odometer (km)** (auto-increments with real GPS ride distance).
  - Preconfigured empty templates (**Engine Oil Change**, **Chain Clean & Lube**, **Air Filter Service**, **Brake Pads & Fluid**, **Spark Plug**, **Tire Pressure & Tread**).
  - Log service completed (`LOG DONE`), add custom items, edit intervals, delete items, and track `OK` / `DUE SOON` / `OVERDUE` status badges persisted via `SharedPreferences`.
  - Quick maintenance icon with live alert counter badge right in the cockpit top bar.
- **GitHub Actions CI:** `.github/workflows/build-android.yml` builds with Java 17 and Flutter `3.50.4` (`flutter analyze`, `flutter test`, `flutter build apk --debug`).
