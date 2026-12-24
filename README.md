# AppTrace Flutter

[![pub package](https://img.shields.io/pub/v/apptrace_flutter.svg)](https://pub.dev/packages/apptrace_flutter)
[![GitHub](https://img.shields.io/badge/GitHub-apptrace--flutter-181717?logo=github)](https://github.com/eng-amanullah/apptrace-flutter)
[![License: MIT](https://img.shields.io/badge/License-MIT-047857.svg)](LICENSE)

A cross-platform Flutter inspector for HTTP traffic, crashes, ANRs, custom events, local DB snapshots, and API mocking — complete with a customizable in-app **Inspector Hub** and draggable floating bubble.

Works across **Android, iOS, Web, macOS, Windows, and Linux**.
Looking for the native Android (Jetpack Compose / OkHttp) SDK? See [apptrace-android](https://github.com/eng-amanullah/apptrace-android) (JitPack).

## Features

- **Unified Activity Feed** — Real-time timeline of HTTP requests, crashes, ANRs, and custom events with filter tabs, method chips, search, and **long-press multi-select delete** (with single `All`/`Clear` toggle, confirmation warning sheet, and back-press exit).
- **Action & Request Detail Screen** — Contextual inspection with `Overview`, `Request`, `Response` (collapsible **Tree / Raw** JSON), `Timing` waterfall, Crash/ANR stack traces, `Mock`, and one-tap **Share cURL / Share Trace / HAR 1.2**.
- **Built-in API Mock Engine** — Intercept matching `Dio`, `package:http`, or global `HttpOverrides` requests:
  - Endpoint-grouped collapsible cards (collapsed by default, expanded when active).
  - Strictly **one active mock per normalized endpoint path** (regardless of HTTP method) with a conflict-warning bottom sheet.
  - Inline Details → Mock editor starts OFF until enabled, shows all methods when mocks exist, and validates before saving.
- **Local DB & Key-Value Inspector** — Inspect SQLite, Drift, Room, Hive, Isar, SharedPreferences, DataStore, SecureStorage, UserDefaults, Keychain, `localStorage`, and IndexedDB snapshots with tab persistence across back navigation.
- **Reusable Design System** — Shared `CommonEmptyState`, `CommonStatusBottomSheet` (`Success`, `Failed`, `Error`, `Warning`), `DeleteConfirmBottomSheet`, and `MockConflictBottomSheet`.
- **Settings & Themes** — Live Light / Dark / System switching, English + বাংলা language support, compact feed density, floating bubble toggle, retention pruning, max body length, and ANR threshold.
- **Zero Predefined Dummy Data** — Starts completely empty by default.

## Install (`pub.dev`)

Add `apptrace_flutter` to your `pubspec.yaml`:

```yaml
dependencies:
  apptrace_flutter: ^1.0.0
```

Then run:

```bash
flutter pub get
```

## Usage

### 1. Initialize AppTrace

```dart
import 'package:apptrace_flutter/apptrace_flutter.dart';

void main() {
  AppTrace.init(
    config: const AppTraceConfig(
      enabled: kDebugMode,
      maxLogs: 300,
      maxBodyLength: 100 * 1024,
    ),
  );
  runApp(const MyApp());
}
```

### 2. Attach to Dio or `package:http`

```dart
// Dio
final dio = Dio()..interceptors.add(AppTrace.dioInterceptor());

// package:http
final client = AppTrace.wrapHttpClient();

// Or intercept unwrapped http/Dio calls globally (Android, iOS & desktop):
AppTrace.enableGlobalHttpOverrides();
```

### 3. Add the Floating Bubble (or Open Directly)

```dart
MaterialApp(
  builder: (context, child) => AppTraceOverlay(
    title: 'AppTrace',
    subtitle: 'com.example.app · Debug',
    child: child ?? const SizedBox.shrink(),
  ),
  home: const HomePage(),
);

// Or push the hub from any button/gesture:
AppTraceInspectorHub.open(context, title: 'AppTrace');
```

### 4. Log Events, Crashes, ANRs, and Mock Rules

```dart
// Custom analytics event
AppTrace.logEvent(
  'checkout_submitted',
  subtitle: 'method: google_pay',
  details: {'amount': 129.00, 'currency': 'USD'},
);

// Crash / uncaught exception
AppTrace.logCrash(error, stackTrace, subtitle: 'CheckoutScreen.dart:92');

// ANR / main-thread stall
AppTrace.logAnr('Main Thread Blocked', blockedMs: 5420);

// API mock rule
AppTrace.addMockRule(
  const MockRule(
    id: 'mock_checkout',
    method: 'POST',
    pathPattern: '/v2/checkout/confirm',
    statusCode: 201,
    delayMs: 150,
    responseBody: '{"orderId":"ord_mock_991","status":"CONFIRMED"}',
  ),
);
```

## Example App

A runnable demo app lives in `/example`:

```bash
cd example && flutter run
```

## Architecture

`apptrace_flutter` mirrors `apptrace-android` using Clean Architecture + **Riverpod** MVI (`InspectorNotifier` / `InspectorState` / `InspectorIntent`) inside a single publishable package:

```text
lib/src/
  core/
    common/     # Config, MVI contracts, formatters (HAR 1.2, share), l10n (en/bn), platform caps
    network/    # Dio interceptor, package:http wrapper, global HttpOverrides
    ui/         # Theme tokens, CommonEmptyState, CommonStatusBottomSheet, MockConflictSheet, JSON tree viewer
  domain/       # Entities (NetworkLog, TraceEvent, MockRule, DbTable, Settings), repo contracts & use cases
  data/         # In-memory repositories, Riverpod DI providers, local notification service
  feature/
    inspector/  # InspectorHubScreen, Riverpod InspectorNotifier, draggable floating bubble
    feed/       # Activity feed tab with filter tabs, search & multi-select delete
    mock/       # Endpoint-grouped collapsible mocks tab, rule editor sheet & inline detail editor
    db/         # Local DB & key-value store inspector tab
    detail/     # Network & event detail screen
    devtools/   # Device Studio screen
    settings/   # Theme, language, retention, density & bubble settings tab
```

## Testing

```bash
flutter analyze
flutter test
```

## License

MIT — see [LICENSE](LICENSE).
