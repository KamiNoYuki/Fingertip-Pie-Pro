import 'dart:convert';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';

import '../../../core/config/app_config.dart';

/// Symmetric AES-ECB/PKCS7 cipher used for activity sign QR payloads.
class ActivityQrCipher {
  ActivityQrCipher({String? key}) : _key = _resolveKey(key);

  final Uint8List _key;

  static Uint8List _resolveKey(String? key) {
    final resolved = key ?? AppConfig.activityQrCipherKey;
    final bytes = Uint8List.fromList(utf8.encode(resolved));
    if (bytes.length != 16 && bytes.length != 24 && bytes.length != 32) {
      throw StateError(
        'ACTIVITY_QR_CIPHER_KEY must be 16, 24, or 32 UTF-8 bytes.',
      );
    }
    return bytes;
  }

  String encrypt(String text) => base64Encode(
    _cipher(true).process(Uint8List.fromList(utf8.encode(text))),
  );

  String decrypt(String text) =>
      utf8.decode(_cipher(false).process(base64.decode(text)));

  PaddedBlockCipherImpl _cipher(bool encrypt) =>
      PaddedBlockCipherImpl(PKCS7Padding(), ECBBlockCipher(AESEngine()))..init(
        encrypt,
        PaddedBlockCipherParameters<KeyParameter, Null>(
          KeyParameter(_key),
          null,
        ),
      );
}
