abstract final class LogSanitizer {
  static final RegExp _bearerPattern = RegExp(
    r'Bearer\s+[A-Za-z0-9\-._~+/]+=*',
    caseSensitive: false,
  );
  static final RegExp _jwtPattern = RegExp(
    r'eyJ[A-Za-z0-9_-]+\.eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+',
  );
  static final RegExp _secretPairPattern = RegExp(
    r'(api[_-]?key|anon[_-]?key|service[_-]?role|secret|password|token|authorization)(\s*[:=]\s*)([^\s,;&"]+)',
    caseSensitive: false,
  );
  static final RegExp _emailPattern = RegExp(
    r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}',
  );
  static const List<String> _sensitiveKeys = [
    'password',
    'token',
    'secret',
    'apikey',
    'api_key',
    'anon_key',
    'authorization',
    'email',
  ];

  static String sanitize(String input) {
    if (input.isEmpty) {
      return input;
    }
    return input
        .replaceAll(_bearerPattern, 'Bearer [REDACTED]')
        .replaceAll(_jwtPattern, '[REDACTED_JWT]')
        .replaceAllMapped(
          _secretPairPattern,
          (match) => '${match.group(1)}${match.group(2)}[REDACTED]',
        )
        .replaceAll(_emailPattern, '[REDACTED_EMAIL]');
  }

  static Map<String, Object?> sanitizeMap(Map<String, Object?> input) {
    final sanitized = <String, Object?>{};
    for (final entry in input.entries) {
      if (_isSensitiveKey(entry.key)) {
        sanitized[entry.key] = '[REDACTED]';
      } else if (entry.value is String) {
        sanitized[entry.key] = sanitize(entry.value! as String);
      } else if (entry.value is Map<String, Object?>) {
        sanitized[entry.key] = sanitizeMap(entry.value! as Map<String, Object?>);
      } else {
        sanitized[entry.key] = entry.value;
      }
    }
    return sanitized;
  }

  static bool _isSensitiveKey(String key) {
    final normalized = key.toLowerCase();
    for (final sensitive in _sensitiveKeys) {
      if (normalized.contains(sensitive)) {
        return true;
      }
    }
    return false;
  }
}
