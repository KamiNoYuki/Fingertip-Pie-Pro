import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:fingertip_pie/features/activity/domain/activity_qr_cipher.dart';
import 'package:fingertip_pie/features/activity/domain/sign_identity_code.dart';

void main() {
  test('matches independent Node AES-256-ECB PKCS7 vectors', () {
    final code = SignIdentityCode();
    expect(
      code.encode(
        userId: 123,
        name: 'Test User',
        correctedTimeMs: 1700000000000,
      ),
      'ptYMOjbxOvbjS69IYtenlLsS1KmVgi9qJxJ8r0Qg6/TwbC+SovDXjnhdD/iEU2FGe3rAYySKv4/WEtGB8Gl3eQ==',
    );
    expect(
      code.encode(userId: 123, name: '张三', correctedTimeMs: 1700000000000),
      'ptYMOjbxOvbjS69IYtenlA9m+Za7IUrS3V3UtxZ/F4eIWrpsdF+wT32hHNvolf7NGsI4jausiG2m1g2HJcaNZQ==',
    );
  });

  test(
    'preserves name and explicit timestamp in the observed payload fields',
    () {
      final encoded = SignIdentityCode().encode(
        userId: 123,
        name: ' 李 "四" ',
        correctedTimeMs: 123456,
      );
      expect(jsonDecode(ActivityQrCipher().decrypt(encoded)), {
        'studentId': 123,
        'name': ' 李 "四" ',
        'date': 123456,
      });
    },
  );

  test(
    'refuses absent identity and timestamps or values unsafe in JavaScript',
    () {
      final code = SignIdentityCode();
      expect(
        () => code.encode(userId: 0, name: 'x', correctedTimeMs: 1),
        throwsArgumentError,
      );
      expect(
        () => code.encode(
          userId: 9007199254740992,
          name: 'x',
          correctedTimeMs: 1,
        ),
        throwsArgumentError,
      );
      expect(
        () => code.encode(userId: 1, name: '  ', correctedTimeMs: 1),
        throwsArgumentError,
      );
      expect(
        () => code.encode(userId: 1, name: 'x', correctedTimeMs: 0),
        throwsArgumentError,
      );
      expect(
        () => code.encode(
          userId: 1,
          name: 'x',
          correctedTimeMs: 9007199254740992,
        ),
        throwsArgumentError,
      );
    },
  );
}
