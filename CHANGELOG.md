## 0.1.0

* Initial release of `apptrace`.
* Added in-memory `AppTraceStore`, `AppTraceEventStore`, and `AppTraceMockStore`.
* Added `AppTraceDioInterceptor` and `AppTraceHttpClient` with pause/resume support, sensitive header redaction, body truncation, and API mock rule interception.
* Added `CurlFormatter` for exporting copy-pastable cURL commands.
* Added modular **Inspector Hub** UI (`Feed`, `Mocks`, `Settings`) with light/dark/system themes, swipeable tabs, and animated bottom navigation.
* Added **Action & Request Detail** screen with `Overview`, `Request`, `Response`, `Timing` waterfall bars, and Crash/ANR stack trace view.
* Added draggable `AppTraceOverlay` floating launcher bubble showing live alert counts.
* Added runnable Flutter example app under `example/`.
