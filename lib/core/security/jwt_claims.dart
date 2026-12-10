import 'dart:convert';

abstract final class JwtClaims {
  /// Claims are hints from the newly issued token; account verification remains
  /// the existing authenticated getUserInfo request, not local JWT decoding.
  static Map<String, dynamic> read(String token) {
    try {
      return jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(token.split('.')[1]))),
      ) as Map<String, dynamic>;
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
}
