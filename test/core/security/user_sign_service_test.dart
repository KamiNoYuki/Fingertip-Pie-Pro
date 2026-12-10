import 'package:flutter_test/flutter_test.dart';
import 'package:fingertip_pie/core/security/user_sign_service.dart';

void main() {
  const fixedNowMs = 1700000000000;
  final service = UserSignService(key: 'EXAMPLE_ACTIVITY_SIGN_KEY_32BYTE');

  test(
    'matches the AES-256-ECB PKCS#7 reference vector at the current time',
    () {
      expect(
        service.makeUserSign(nowMs: fixedNowMs),
        'yWwcLa8xsd5yMqRMpj/GUA==',
      );
    },
  );

  test('matches the reference vector with a positive time distance', () {
    expect(
      service.makeUserSign(nowMs: fixedNowMs, timeDistanceMs: 1000),
      'n0Y9Y29xkzmCogS1xUTe7w==',
    );
  });

  test('matches the reference vector with a negative time distance', () {
    expect(
      service.makeUserSign(nowMs: fixedNowMs, timeDistanceMs: -1000),
      'eseRurk4f80/DBcnTPHUuw==',
    );
  });

  test('default configuration key works and rejects invalid AES key lengths', () {
    expect(UserSignService().makeUserSign(nowMs: fixedNowMs), isNotEmpty);
    expect(() => UserSignService(key: 'too-short'), throwsStateError);
  });
}
