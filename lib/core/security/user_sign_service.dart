import 'dart:convert';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';

import '../config/app_config.dart';

/// Creates the request signature required by the activity API.
///
/// The cipher is initialized per call to keep the service stateless and safe
/// to reuse across requests.
class UserSignService {
  UserSignService({String? key}) : _key = _resolveKey(key);

  final Uint8List _key;

  static Uint8List _resolveKey(String? key) {
    final resolved = key ?? AppConfig.activityUserSignKey;
    final bytes = Uint8List.fromList(utf8.encode(resolved));
    if (bytes.length != 16 && bytes.length != 24 && bytes.length != 32) {
      throw StateError(
        'ACTIVITY_USER_SIGN_KEY must be 16, 24, or 32 UTF-8 bytes.',
      );
    }
    return bytes;
  }

  String makeUserSign({int timeDistanceMs = 0, int? nowMs}) {
    final timestampMs =
        (nowMs ?? DateTime.now().millisecondsSinceEpoch) + timeDistanceMs;
    final plaintext = Uint8List.fromList(utf8.encode(timestampMs.toString()));
    final cipher =
        PaddedBlockCipherImpl(PKCS7Padding(), ECBBlockCipher(AESEngine()))
          ..init(
            true,
            PaddedBlockCipherParameters<KeyParameter, Null>(
              KeyParameter(_key),
              null,
            ),
          );
    return base64Encode(cipher.process(plaintext));
  }
}
