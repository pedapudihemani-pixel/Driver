# RoutePulse - Driver Location Tracking & Offline Sync

<p align="left">
  <img src="assets/images/app_logo.png" alt="RoutePulse Logo" width="84" />
</p>

Flutter application built for the Driver Location Tracking and Offline Synchronization technical assessment.

It demonstrates:
- Start/stop driver GPS tracking using simulated route updates
- Offline-first local persistence with SQLite so pending points survive app restarts
- Automatic sync when connectivity returns, with retry handling and backoff
- Duplicate prevention using stable client-generated UUIDs
- Clean separation of UI, Cubit state management, repository, local DB, and mock API
- Automated unit, Cubit, and widget tests

## Setup

### Requirements
- Flutter 3.24+ (tested on Flutter 3.47.8 / Dart 3.13.7)

### Run locally
```bash
flutter pub get
flutter run
```

### Run checks & tests
```bash
flutter analyze
flutter test
```

## Architecture

The codebase is split into data and presentation layers using `flutter_bloc` (`Cubit`) for state management:

```text
lib/
├── core/
│   └── constants/
│       └── app_constants.dart
├── data/
│   ├── local/
│   │   └── location_local_data_source.dart   # SQLite storage (sqflite / ffi)
│   ├── models/
│   │   └── location_record.dart              # LocationRecord model & SyncStatus
│   ├── remote/
│   │   └── location_remote_data_source.dart  # Mock REST API with idempotency check
│   ├── repositories/
│   │   └── location_repository.dart          # Outbox queue, sync lock, retry backoff
│   └── services/
│       ├── connectivity_service.dart         # Device network listener (connectivity_plus)
│       └── location_provider.dart            # Simulated urban route generator
├── presentation/
│   ├── cubit/
│   │   ├── tracking_cubit.dart
│   │   └── tracking_state.dart
│   ├── screens/
│   │   ├── splash_screen.dart
│   │   └── driver_tracking_screen.dart
│   ├── theme/
│   │   └── app_theme.dart
│   └── widgets/
│       ├── app_logo_badge.dart
│       ├── location_record_tile.dart
│       ├── sync_metrics_strip.dart
│       └── tracking_hero_card.dart
└── main.dart
```

### Technical Decisions

- **Offline-first writes**: Every GPS fix is saved to SQLite first as `pending`, then synced if online. If the app crashes mid-upload, any `syncing` rows are reset back to `pending` on startup so nothing gets stuck.
- **SQLite over SharedPreferences**: SQLite gives proper indexing on `(sync_status, recorded_at)` for FIFO uploads, primary-key deduplication, and works cleanly in unit tests via `sqflite_common_ffi`.
- **Single-flight sync queue**: `LocationRepository.syncPendingRecords()` guards against overlapping sync runs with a lock flag. If new points arrive while a sync pass is running, a follow-up pass runs right after.
- **Retry with backoff**: Failed uploads increment `retry_count`, save the error message, and schedule a retry with exponential backoff (up to 5 attempts). Manual "Sync Now" retries all failed records immediately.
- **Duplicate prevention**: Each record gets a UUID v4 (`id`) when captured. Locally, `id` is the SQLite `PRIMARY KEY` (`ConflictAlgorithm.ignore`). On the mock API side, `MockLocationApiService` tracks received `client_record_id` values so a retry after a network timeout will not create a duplicate row on the server.

## Testing Offline Flow on Device / Emulator

1. Tap **Start Tracking** to begin recording GPS points (they sync automatically while online).
2. Turn off **Wi-Fi / Mobile Data** (or toggle Airplane Mode) on the device -> the status switches to **Offline** automatically via `connectivity_plus`, and new points save locally as **Pending**.
3. Close and reopen the app -> all pending records remain loaded from local SQLite storage.
4. Turn **Wi-Fi / Mobile Data** back on -> pending records automatically upload to the mock API and update to **Synced**.

## Automated Tests

- `test/location_sync_repository_test.dart`
  - Persisting offline records to SQLite across a simulated app restart (closing and reopening the DB file)
  - Auto-syncing pending records when connectivity returns
  - Tracking failed uploads, retry counts, and recovery when the API comes back
  - Preventing duplicates locally and on the mock server using stable IDs
- `test/tracking_cubit_test.dart`
  - Cubit tracking lifecycle, offline queueing, filtering, and reconnect sync
- `test/widget_test.dart`
  - Dashboard rendering and start/stop tracking interaction

---

## Background Location Tracking (Android & iOS)

Background services are not implemented in this project per the instructions, but below is how I would structure continuous tracking in production.

### Android
- **Foreground Service**: Run location collection inside a Foreground Service declared with `android:foregroundServiceType="location"` and a persistent notification while a driver shift is active. This keeps tracking running when the app is minimized or the screen is locked.
- **Permissions**: Request `ACCESS_FINE_LOCATION` first, then `ACCESS_BACKGROUND_LOCATION` (Android 10+) with a clear explanation dialog.
- **Location updates**: Use `FusedLocationProviderClient` with a sensible interval and `minUpdateDistanceMeters` so stationary drivers don't drain battery.
- **Deferred sync**: Always write fixes to SQLite locally. Use `WorkManager` with `NetworkType.CONNECTED` and exponential backoff to upload pending batches whenever connectivity returns.
- **OS restrictions**: Doze mode and App Standby throttle background timers and network calls, and OEMs (Xiaomi, Samsung, OnePlus, etc.) often kill background processes aggressively. Guiding drivers to disable battery optimization for the app during onboarding is usually necessary for reliable fleet tracking.

### iOS
- **CoreLocation**: Enable `location` under `UIBackgroundModes` in `Info.plist`, request `Always` location permission (after `When In Use`), and configure `CLLocationManager` with:
  - `allowsBackgroundLocationUpdates = true`
  - `pausesLocationUpdatesAutomatically = false` (during an active shift)
  - `showsBackgroundLocationIndicator = true`
  - `activityType = .automotiveNavigation` and an appropriate `distanceFilter`
- **Deferred sync**: Persist fixes to SQLite immediately and upload in batches (e.g., 20-50 points per request) using `URLSession` background sessions or `BGProcessingTask` when connectivity is restored.
- **OS restrictions**: iOS limits background execution time for network requests and periodically prompts users to confirm `Always` location access. Batching uploads keeps network time within OS budgets.

### Force-Close Behavior
- **Android**: When a user swipes the app away from Recents, the OS terminates the process. Although a `START_STICKY` foreground service can be restarted on stock Android, many OEMs treat a user swipe as an intentional stop and will not restart it until the user opens the app again. Pending SQLite records stay safe on disk and sync on next launch.
- **iOS**: Swiping the app up from the App Switcher immediately stops standard continuous `startUpdatingLocation()` updates, and iOS will not relaunch the app for normal GPS tracking. The only partial workaround is registering for **Significant-Change Location Monitoring** or region geofencing before termination — iOS can wake the app briefly in the background after large movements (~500m+), which lets you flush pending SQLite records or show a local notification reminding the driver to reopen the app.
