/// Cross-platform Flutter inspector for HTTP traffic, crashes, ANRs, custom
/// events, and API mocking.
///
/// Multi-module Clean Architecture matching `apptrace-android`:
/// - `domain` (`apptrace_domain`) — pure entities, `CurlFormatter`, repository contracts, use cases
/// - `data` (`apptrace_data`) — in-memory repos, notifications, Riverpod DI, [AppTraceCore]
/// - `core/common` (`apptrace_core_common`) — config, formatters, l10n, MVI contract, platform helpers
/// - `core/network` (`apptrace_core_network`) — Dio interceptor, `http.Client` wrapper, `HttpOverrides`
/// - `core/ui` (`apptrace_core_ui`) — design-system theme & reusable UI components
/// - `feature/feed` (`apptrace_feature_feed`) — unified HTTP / crash / ANR / event feed tab
/// - `feature/mock` (`apptrace_feature_mock`) — API mocking tab & editors
/// - `feature/db` (`apptrace_feature_db`) — local database inspector tab
/// - `feature/detail` (`apptrace_feature_detail`) — network & event detail screen
/// - `feature/settings` (`apptrace_feature_settings`) — settings tab
/// - `feature/devtools` (`apptrace_feature_devtools`) — device studio screen
/// - `feature/inspector` (`apptrace_feature_inspector`) — Inspector Hub shell & floating bubble
library;

// Facade
export 'src/apptrace.dart';

// Domain & Data modules
export 'package:apptrace_flutter/src/domain/apptrace_domain.dart';
export 'package:apptrace_flutter/src/data/apptrace_data.dart';

// Core modules
export 'package:apptrace_flutter/src/core/common/apptrace_core_common.dart';
export 'package:apptrace_flutter/src/core/network/apptrace_core_network.dart';
export 'package:apptrace_flutter/src/core/ui/apptrace_core_ui.dart';

// Feature modules (1:1 with apptrace-android)
export 'package:apptrace_flutter/src/feature/db/apptrace_feature_db.dart';
export 'package:apptrace_flutter/src/feature/detail/apptrace_feature_detail.dart';
export 'package:apptrace_flutter/src/feature/devtools/apptrace_feature_devtools.dart';
export 'package:apptrace_flutter/src/feature/feed/apptrace_feature_feed.dart';
export 'package:apptrace_flutter/src/feature/inspector/apptrace_feature_inspector.dart';
export 'package:apptrace_flutter/src/feature/mock/apptrace_feature_mock.dart';
export 'package:apptrace_flutter/src/feature/settings/apptrace_feature_settings.dart';
