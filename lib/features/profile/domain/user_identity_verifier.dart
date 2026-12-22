import '../../../core/security/jwt_claims.dart';
import '../data/models/user_model.dart';

/// Verifies that a fetched user profile belongs to [expectedOpenId] and
/// populates `user.openId` when the server omits it from `getUserInfo`.
UserModel? verifyUserIdentity({
  required UserModel user,
  required String expectedOpenId,
  String? token,
  bool allowTrimmedResponseOpenId = false,
  bool requireProfileId = false,
}) {
  final normalizedExpected = expectedOpenId.trim();
  if (normalizedExpected.isEmpty) return null;
  if (requireProfileId && (user.id == null || user.userId == null)) {
    return null;
  }

  final trimmedToken = token?.trim();
  final hasToken = trimmedToken != null && trimmedToken.isNotEmpty;
  final tokenOpenId = hasToken ? JwtClaims.openId(trimmedToken) : null;
  final tokenUserId = hasToken ? JwtClaims.userId(trimmedToken) : null;

  final rawResponseOpenId = user.openId;
  final trimmedResponseOpenId = rawResponseOpenId?.trim();
  final hasResponseOpenId =
      trimmedResponseOpenId != null && trimmedResponseOpenId.isNotEmpty;

  if (hasResponseOpenId) {
    final matchesOpenId = allowTrimmedResponseOpenId
        ? trimmedResponseOpenId == normalizedExpected
        : rawResponseOpenId == expectedOpenId;
    if (!matchesOpenId) return null;
    if (tokenOpenId != null && tokenOpenId != normalizedExpected) return null;
    if (tokenUserId != null &&
        user.userId != null &&
        tokenUserId != user.userId) {
      return null;
    }
    return user;
  }

  if (user.userId == null ||
      tokenOpenId != normalizedExpected ||
      tokenUserId == null ||
      tokenUserId != user.userId) {
    return null;
  }
  return user.copyWith(openId: normalizedExpected);
}
