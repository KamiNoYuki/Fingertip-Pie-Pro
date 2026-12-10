import 'dart:convert';

import 'activity_qr_cipher.dart';

/// Encodes the identity payload observed in the mini app. The caller must
/// obtain an independently verified current user and corrected timestamp.
/// This is neither a QR image nor evidence that a server will accept it.
class SignIdentityCode {
  String encode({
    required int userId,
    required String name,
    required int correctedTimeMs,
  }) {
    const maxJsSafeInteger = 9007199254740991;
    if (userId <= 0 ||
        userId > maxJsSafeInteger ||
        name.trim().isEmpty ||
        correctedTimeMs <= 0 ||
        correctedTimeMs > maxJsSafeInteger) {
      throw ArgumentError('身份信息或时间不可用');
    }
    final json = jsonEncode({
      'studentId': userId,
      'name': name,
      'date': correctedTimeMs,
    });
    return ActivityQrCipher().encrypt(json);
  }
}
