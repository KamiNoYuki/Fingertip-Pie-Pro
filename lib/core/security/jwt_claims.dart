import 'dart:convert';

abstract final class JwtClaims {
  /// Claims are hints from the newly issued token; account verification remains
  /// the existing authenticated getUserInfo request, not local JWT decoding.
  static Map<String, dynamic> read(String token) {
    final parts = token.split('.');
    if (parts.length != 3) return const {};
    try {
      final decoded = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );
      return decoded is Map<String, dynamic> ? decoded : const {};
    } catch (_) {
      return const {};
    }
  }

  static String? studyNumber(String token) {
    final claims = read(token);
    final auth = claims['auth'];
    final value =
        claims['studyNumber'] ?? (auth is Map ? auth['studyNumber'] : null);
    return value is String && value.trim().isNotEmpty ? value.trim() : null;
  }

  static String? openId(String token) {
    final claims = read(token);
    final auth = claims['auth'];
    final value = claims['openId'] ?? (auth is Map ? auth['openId'] : null);
    return value is String && value.trim().isNotEmpty ? value.trim() : null;
  }

  static int? userId(String token) {
    final claims = read(token);
    final auth = claims['auth'];
    final value = claims['userId'] ?? (auth is Map ? auth['userId'] : null);
    if (value is int) return value;
    if (value is num && value.isFinite && value == value.toInt()) {
      return value.toInt();
    }
    if (value is String) return int.tryParse(value.trim());
    return null;
  }
}
