# AppTrace

A pure-Dart, cross-platform Flutter inspector for HTTP traffic, crashes, ANRs, custom events, and API mocking — complete with a customizable in-app **Inspector Hub** and draggable floating bubble.

No native platform channels required: works identically across **Android, iOS, Web, macOS, Windows, and Linux**.

## Features

- **Unified Activity Feed** — Real-time timeline of HTTP requests, crashes, ANRs, and custom events with summary counters, search, and filter chips.
- **Action & Request Detail Screen** — Contextual inspection with `Overview` (connection metadata + latency waterfall), `Request`, `Response` (pretty JSON), `Timing`, Crash/ANR stack traces, and one-tap **Share cURL / Share Trace**.
- **Built-in API Mock Engine** — Intercept matching `Dio` or `package:http` requests and return custom JSON payloads, status codes, and simulated latency.
- **Settings & Theme Customization** — Live Light / Dark / System switching, compact feed density, floating bubble toggle & dock position, retention period, max body length, ANR threshold, and redacted header overview.
- **Draggable Floating Bubble** — Wraps your app root with `AppTraceOverlay` and displays a live count of alerts (failed HTTP requests + crashes + ANRs).
- **Privacy by Default** — Automatic masking of sensitive headers (`Authorization`, `Cookie`, `Set-Cookie`, `Proxy-Authorization`, `X-Api-Key`) and body truncation safeguards.
- **Modular UI** — `Feed`, `Mocks`, and `Settings` tabs live in dedicated modules under `lib/src/ui/tabs/` for easy extension.

## Getting Started

Add `apptrace` to your `pubspec.yaml`:

```yaml
dependencies:
  apptrace_flutter: ^0.1.0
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

## Architecture (Multi-Platform Ready)

`apptrace` uses a **5-module Clean Architecture** (`Riverpod` + `SOLID` repository contracts) so every platform (`Android`, `iOS`, `Web`, `macOS`, `Windows`, `Linux`) shares the same core and UI while platform integrations plug in cleanly:

```text
lib/src/
  core/       # Config, Riverpod DI, formatters (cURL, HAR 1.2, share), l10n (en/bn), platform caps
  domain/     # Pure entities & repository contracts (Network, Events, Mocks, Local DB, Settings, Notifications)
  data/       # In-memory repos, Dio/http/HttpOverrides adapters, local notification service
  shared/     # Design-system tokens, edge-to-edge blur header, badges, share & export sheets
  feature/    # Modular UI tabs & screens (Feed, Detail, Overlay, Mocks, DB, Settings)
```

### Extending for Web, Native Plugins, or Persistent Backends
- Override any repository provider (`networkLogRepositoryProvider`, `traceEventRepositoryProvider`, `mockRuleRepositoryProvider`, `localDbRepositoryProvider`, `settingsRepositoryProvider`) inside a `ProviderScope` to plug in SQLite/Drift, Hive, IndexedDB, or Web `localStorage`.
- Use `AppTracePlatform` to check runtime capabilities (`isWeb`, `supportsGlobalHttpOverrides`, `supportsLocalNotifications`).
- Add new inspector tabs under `lib/src/feature/<name>/` and register them in `AppTraceInspectorHub`.

## Testing

```bash
flutter analyze
flutter test
```
