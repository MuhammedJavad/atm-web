import 'dart:convert';

/// Snowflake IDs exceed JavaScript's exact integer range. Keep their decimal
/// spelling across jsonDecode/jsonEncode instead of ever converting to a double.
final class ApiId {
  ApiId(this.value) {
    if (!RegExp(r'^[1-9][0-9]*$').hasMatch(value) ||
        BigInt.parse(value) > BigInt.parse('18446744073709551615')) {
      throw const FormatException('Invalid API identifier.');
    }
  }
  final String value;
}

abstract final class ApiJson {
  // Quoted strings are matched whole, so number-looking text is never changed.
  static final _tokens = RegExp(
    r'"(?:\\.|[^"\\])*"|-?\d+(?:\.\d+)?(?:[eE][+-]?\d+)?',
  );
  static Object? decode(String source) => jsonDecode(
    source.replaceAllMapped(_tokens, (match) {
      final token = match[0]!;
      if (RegExp(r'^\d{16,}$').hasMatch(token)) return '"$token"';
      return token;
    }),
  );

  static String encode(Object? value) {
    if (value is ApiId) return value.value;
    if (value is Map<String, Object?>) {
      return '{${value.entries.map((entry) => '${jsonEncode(entry.key)}:${encode(entry.value)}').join(',')}}';
    }
    if (value is List<Object?>) return '[${value.map(encode).join(',')}]';
    return jsonEncode(value);
  }

  static String id(Object? value) {
    final text = value is String
        ? value
        : value is int
        ? value.toString()
        : '';
    return ApiId(text).value;
  }
}
