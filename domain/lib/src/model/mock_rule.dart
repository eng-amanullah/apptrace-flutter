/// Immutable API mock rule used by [AppTraceCore] adapters to intercept requests.
class MockRule {
  final String id;
  final bool enabled;
  final String method;
  final String pathPattern;
  final int statusCode;
  final int delayMs;
  final String responseBody;
  final Map<String, String> responseHeaders;

  const MockRule({
    required this.id,
    this.enabled = true,
    required this.method,
    required this.pathPattern,
    this.statusCode = 200,
    this.delayMs = 0,
    this.responseBody = '{"mocked":true}',
    this.responseHeaders = const {
      'content-type': 'application/json',
      'x-apptrace-mock': 'true',
    },
  });

  /// Returns `true` when this enabled rule matches [requestMethod] and [url].
  bool matches(String requestMethod, String url) {
    if (!enabled) return false;
    final methodMatch =
        method.toUpperCase() == 'ANY' ||
        method.toUpperCase() == requestMethod.toUpperCase();
    if (!methodMatch) return false;

    final pattern = pathPattern.trim();
    if (pattern.isEmpty) return false;

    final uri = Uri.tryParse(url);
    final path = uri?.path ?? url;
    final pathWithQuery = (uri != null && uri.hasQuery)
        ? '${uri.path}?${uri.query}'
        : path;

    if (pattern.startsWith('*') &&
        pattern.endsWith('*') &&
        pattern.length > 2) {
      final inner = pattern.substring(1, pattern.length - 1);
      return url.contains(inner);
    }

    return path == pattern ||
        pathWithQuery == pattern ||
        path.startsWith(pattern) ||
        url.contains(pattern);
  }

  /// Returns `true` if [other] is a different, currently enabled mock rule targeting the
  /// same normalized endpoint path pattern (regardless of HTTP method — only one mock
  /// may be active per endpoint at a time).
  bool conflictsWith(MockRule other) {
    if (id == other.id || !other.enabled) return false;
    final a = pathPattern.trim().replaceAll(RegExp(r'/+$'), '').toLowerCase();
    final b = other.pathPattern
        .trim()
        .replaceAll(RegExp(r'/+$'), '')
        .toLowerCase();
    return a.isNotEmpty && b.isNotEmpty && a == b;
  }

  /// Finds all currently active rules in [allRules] that conflict with enabling [target].
  static List<MockRule> findConflictingActive(
    MockRule target,
    List<MockRule> allRules,
  ) => allRules.where((rule) => target.conflictsWith(rule)).toList();

  MockRule copyWith({
    String? id,
    bool? enabled,
    String? method,
    String? pathPattern,
    int? statusCode,
    int? delayMs,
    String? responseBody,
    Map<String, String>? responseHeaders,
  }) {
    return MockRule(
      id: id ?? this.id,
      enabled: enabled ?? this.enabled,
      method: method ?? this.method,
      pathPattern: pathPattern ?? this.pathPattern,
      statusCode: statusCode ?? this.statusCode,
      delayMs: delayMs ?? this.delayMs,
      responseBody: responseBody ?? this.responseBody,
      responseHeaders: responseHeaders ?? this.responseHeaders,
    );
  }
}
