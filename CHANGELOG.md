## 1.0.0

* Consolidated all internal modules under `lib/src/` for direct `pub.dev` publishing (zero `path:` dependencies).
* Added full parity with `apptrace-android` `v1.0.0`:
  * Shared `CommonEmptyState`, `CommonStatusBottomSheet` (`Success`, `Failed`, `Error`, `Warning`), `DeleteConfirmBottomSheet`, and `MockConflictBottomSheet`.
  * Endpoint-grouped collapsible mock cards (collapsed by default, automatically expanded when active).
  * Strictly one active mock per normalized endpoint path regardless of HTTP method.
  * Details → Mock defaults OFF when no mock exists, lists all methods when mocks exist, and validates before saving.
  * Long-press multi-select & delete on Activity Feed and Mocks with single `All` / `Clear` toggle, confirmation warning sheet, `PopScope` back handling, and stale-ID pruning.
  * Riverpod MVI tab-state persistence (`activeDbTab`, `networkDetailTabs`, `eventDetailTabs`).
  * Renamed `sample/` to `example/` with zero predefined dummy mocks.

## 0.1.0

* Initial release of `apptrace_flutter`.
* Added in-memory `AppTraceStore`, `AppTraceEventStore`, and `AppTraceMockStore`.
* Added `AppTraceDioInterceptor` and `AppTraceHttpClient` with pause/resume support, sensitive header redaction, body truncation, and API mock rule interception.
* Added `CurlFormatter` for exporting copy-pastable cURL commands.
* Added modular **Inspector Hub** UI (`Activity`, `Mocks`, `DB`, `Settings`) with light/dark/system themes.
* Added draggable `AppTraceOverlay` floating launcher bubble showing live alert counts.
