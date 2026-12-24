import 'dart:convert';

/// Category of non-HTTP event recorded in [AppTraceCore].
enum TraceEventType { crash, anr, event }

/// Immutable representation of a crash, ANR, or custom analytics event.
class TraceEvent {
  final String id;
  final TraceEventType type;
  final String title;
  final String subtitle;
  final String meta;
  final DateTime timestamp;
  final Object? details;
  final String? stackTrace;
  final int? blockedMs;

  const TraceEvent({
    required this.id,
    required this.type,
    required this.title,
    this.subtitle = '',
    this.meta = '',
    required this.timestamp,
    this.details,
    this.stackTrace,
    this.blockedMs,
  });

  /// Short uppercase badge label matching the Inspector Hub design.
  String get badgeLabel {
    switch (type) {
      case TraceEventType.crash:
        return 'CRASH';
      case TraceEventType.anr:
        return 'ANR';
      case TraceEventType.event:
        return 'EVENT';
    }
  }

  /// Secondary monospace label beneath the badge.
  String get secondaryLabel {
    switch (type) {
      case TraceEventType.crash:
        return 'FATAL';
      case TraceEventType.anr:
        if (blockedMs != null) {
          return '${(blockedMs! / 1000).toStringAsFixed(1)}s';
        }
        return 'BLOCK';
      case TraceEventType.event:
        return 'TRACK';
    }
  }

  /// Pretty-printed JSON or string version of [details].
  String? get formattedDetails {
    final value = details;
    if (value == null) return null;
    if (value is String) {
      final trimmed = value.trim();
      if ((trimmed.startsWith('{') && trimmed.endsWith('}')) ||
          (trimmed.startsWith('[') && trimmed.endsWith(']'))) {
        try {
          return const JsonEncoder.withIndent('  ')
              .convert(jsonDecode(trimmed));
        } catch (_) {
          return value;
        }
      }
      return value;
    }
    if (value is Map || value is List) {
      try {
        return const JsonEncoder.withIndent('  ').convert(value);
      } catch (_) {
        return value.toString();
      }
    }
    return value.toString();
  }
}
