import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:fingertip_pie/core/config/app_config.dart';
import 'package:fingertip_pie/features/activity/domain/activity_qr_cipher.dart';
import 'package:fingertip_pie/features/activity/domain/activity_sign_qr.dart';

String _encryptQr(Map<String, Object?> payload) =>
    ActivityQrCipher().encrypt(jsonEncode(payload));

String get signVector => _encryptQr({
  'type': 1,
  'buttonType': 1,
  'activityId': 123,
  'signId': 456,
  'currentTime': 1700000000000,
  'refreshTime': 60,
  'isHide': 2,
  'buttonName': '签到',
});

String get outVector => _encryptQr({
  'type': 1,
  'buttonType': 2,
  'activityId': '123',
  'signId': '456',
});

String get enrollmentVector => _encryptQr({
  'type': 2,
  'activityId': 123,
});

String get missingVector => _encryptQr({
  'type': 1,
  'buttonType': 1,
  'activityId': 123,
});

void main() {
  final decoder = ActivitySignQrDecoder();
  final qrBase = AppConfig.activityQrBaseUrl;
  final qrHost = AppConfig.activityQrHost;
  final signQrPath = AppConfig.activityQrAllowedPaths.firstWhere(
    (path) => path != AppConfig.activityQrBaseUri.path,
    orElse: () => '${AppConfig.activityQrBaseUri.path}/sign',
  );

  test('scanner accepts raw ciphertext and extracts a sign-in payload', () {
    final result = decoder.decode(
      signVector,
      entry: ActivityQrEntry.scanner,
      nowMs: 1700000060000,
      timeDistanceMs: 0,
    );
    expect(result.activityId, '123');
    expect(result.signId, '456');
    expect(result.buttonType, 1);
    expect(result.payload['isHide'], 2);
    expect(result.freshness, ActivityQrFreshness.notExpired);
  });
  test('detail accepts encoded URL only for the current activity', () {
    final url = '$qrBase?code=${Uri.encodeComponent(signVector)}';
    expect(
      decoder
          .decode(
            url,
            entry: ActivityQrEntry.detail,
            expectedActivityId: '123',
            nowMs: 1700000060000,
            timeDistanceMs: 0,
          )
          .signId,
      '456',
    );
    expect(
      decoder
          .decode(
            Uri.encodeComponent(url),
            entry: ActivityQrEntry.detail,
            expectedActivityId: '123',
            nowMs: 1700000060000,
            timeDistanceMs: 0,
          )
          .signId,
      '456',
    );
    expect(
      () => decoder.decode(
        url,
        entry: ActivityQrEntry.detail,
        expectedActivityId: '999',
        nowMs: 0,
      ),
      throwsFormatException,
    );
    expect(
      () => decoder.decode(
        signVector,
        entry: ActivityQrEntry.detail,
        expectedActivityId: '123',
        nowMs: 0,
      ),
      throwsFormatException,
    );
  });
  test('accepts the sign URL with unescaped Base64 characters', () {
    final url = 'https://$qrHost$signQrPath?code=$signVector';
    for (final entry in ActivityQrEntry.values) {
      final result = decoder.decode(
        url,
        entry: entry,
        expectedActivityId: '123',
        nowMs: 1700000060000,
        timeDistanceMs: 0,
      );
      expect(result.activityId, '123');
      expect(result.signId, '456');
    }
  });
  test('clock offset and exact expiry boundary follow the mini app', () {
    ActivityQrFreshness at(int now, int? offset) => decoder
        .decode(
          signVector,
          entry: ActivityQrEntry.scanner,
          nowMs: now,
          timeDistanceMs: offset,
        )
        .freshness;
    expect(at(1700000060000, 0), ActivityQrFreshness.notExpired);
    expect(at(1700000060001, 0), ActivityQrFreshness.expired);
    expect(at(1700000059500, 501), ActivityQrFreshness.expired);
    expect(at(1700000060001, null), ActivityQrFreshness.unverified);
    expect(at(1699999999999, 0), ActivityQrFreshness.unverified);
    expect(
      decoder
          .decode(
            outVector,
            entry: ActivityQrEntry.scanner,
            nowMs: 1700000000000,
            timeDistanceMs: 0,
          )
          .freshness,
      ActivityQrFreshness.noTimestamp,
    );
  });
  test(
    'rejects invalid codes, other purposes, missing ids, and deceptive URLs',
    () {
      for (final value in [
        enrollmentVector,
        missingVector,
        'not a QR',
        '$qrBase.fake?code=$signVector',
        'https://$qrHost$signQrPath/fake?code=$signVector',
        'https://attacker.example${AppConfig.activityQrBaseUri.path}?code=$signVector',
        '$qrBase?code=one&code=two',
      ]) {
        expect(
          () => decoder.decode(value, entry: ActivityQrEntry.scanner, nowMs: 0),
          throwsFormatException,
          reason: value,
        );
      }
      expect(
        decoder
            .decode(outVector, entry: ActivityQrEntry.scanner, nowMs: 0)
            .buttonType,
        2,
      );
    },
  );
}
