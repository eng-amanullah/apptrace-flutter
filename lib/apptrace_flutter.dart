/// Cross-platform Flutter inspector for HTTP traffic, crashes, ANRs, custom
/// events, and API mocking.
///
/// Organized into 5 top-level Clean Architecture modules:
/// - `core` — config, formatting, Riverpod DI providers
/// - `domain` — pure entities & repository contracts
/// - `data` — in-memory repository implementations & Dio/`http` adapters
/// - `shared` — design-system tokens & reusable UI components
/// - `feature` — modular UI screens & tabs (`inspector`, `mocks`, `settings`)
library;

// Facade
export 'src/apptrace.dart';

// Module: core
export 'src/core/config/apptrace_config.dart';
export 'src/core/di/apptrace_providers.dart';
export 'src/core/format/curl_formatter.dart';
export 'src/core/format/har_formatter.dart';
export 'src/core/format/trace_share_formatter.dart';
export 'src/core/l10n/apptrace_strings.dart';
export 'src/core/platform/apptrace_platform.dart';

// Module: domain
export 'src/domain/entities/db_entry.dart';
export 'src/domain/entities/inspector_settings.dart';
export 'src/domain/entities/mock_rule.dart';
export 'src/domain/entities/network_log.dart';
export 'src/domain/entities/trace_event.dart';
export 'src/domain/repositories/local_db_repository.dart';
export 'src/domain/repositories/mock_rule_repository.dart';
export 'src/domain/repositories/network_log_repository.dart';
export 'src/domain/repositories/notification_service.dart';
export 'src/domain/repositories/settings_repository.dart';
export 'src/domain/repositories/trace_event_repository.dart';

// Module: data
export 'src/data/adapters/apptrace_dio_interceptor.dart';
export 'src/data/adapters/apptrace_http_client.dart';
export 'src/data/adapters/apptrace_http_overrides.dart';
export 'src/data/notifications/apptrace_notification_service.dart';
export 'src/data/repositories/in_memory_local_db_repository.dart';
export 'src/data/repositories/in_memory_mock_rule_repository.dart';
export 'src/data/repositories/in_memory_network_log_repository.dart';
export 'src/data/repositories/in_memory_settings_repository.dart';
export 'src/data/repositories/in_memory_trace_event_repository.dart';

// Module: shared
export 'src/shared/theme/apptrace_theme.dart';
export 'src/shared/widgets/apptrace_components.dart';
export 'src/shared/widgets/collapsible_headers_card.dart';
export 'src/shared/widgets/edge_to_edge_blur.dart';
export 'src/shared/widgets/json_tree_viewer.dart';
export 'src/shared/widgets/session_export_sheet.dart';
export 'src/shared/widgets/share_options_sheet.dart';

// Module: feature
export 'src/feature/database/database_tab.dart';
export 'src/feature/devtools/device_studio_screen.dart';
export 'src/feature/inspector/overlay/apptrace_floating_bubble.dart';
export 'src/feature/inspector/screens/action_detail_screen.dart';
export 'src/feature/inspector/screens/inspector_hub_screen.dart';
export 'src/feature/inspector/tabs/feed_tab.dart';
export 'src/feature/mocks/add_mock_rule_sheet.dart';
export 'src/feature/mocks/inline_mock_editor.dart';
export 'src/feature/mocks/mocks_tab.dart';
export 'src/feature/settings/settings_tab.dart';
