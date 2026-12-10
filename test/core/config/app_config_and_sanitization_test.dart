import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/config/app_config.dart';
import 'package:fingertip_pie/core/security/user_sign_service.dart';
import 'package:fingertip_pie/core/services/update_check_service.dart';
import 'package:fingertip_pie/features/activity/domain/activity_qr_cipher.dart';
import 'package:fingertip_pie/features/privacy/presentation/privacy_pages.dart';
import 'package:fingertip_pie/features/settings/presentation/pages/about_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/stub_adapter.dart';

void main() {
  test('AppConfig ships safe RFC 2606 defaults and valid AES key lengths', () {
    expect(AppConfig.activityApiBaseUrl, 'https://activity.example.invalid');
    expect(AppConfig.activityApiHost, 'activity.example.invalid');
    expect(AppConfig.activityAllowedHosts, {'activity.example.invalid'});
    expect(AppConfig.activityQrBaseUrl, 'https://qr.example.invalid/qrcode');
    expect(AppConfig.activityQrHost, 'qr.example.invalid');
    expect(AppConfig.activityQrAllowedPaths, {'/qrcode', '/qrcode/sign'});
    expect(AppConfig.courseApiBaseUrl, 'https://course.example.invalid');
    expect(AppConfig.courseApiHost, 'course.example.invalid');
    expect(AppConfig.courseAppId, 'example-course-app');
    expect(AppConfig.updateCheckEndpoint, isEmpty);
    expect(AppConfig.contactEmail, isEmpty);
    expect(AppConfig.openIdGuideUrl, startsWith('https://docs.example.invalid/'));
    expect(ApiEndpoints.login, startsWith('/api/v1/'));

    expect(
      utf8.encode(AppConfig.activityUserSignKey).length,
      anyOf(16, 24, 32),
    );
    expect(
      utf8.encode(AppConfig.activityQrCipherKey).length,
      anyOf(16, 24, 32),
    );
  });

  test('AES cipher services validate key lengths and accept defaults', () {
    expect(() => UserSignService().makeUserSign(nowMs: 1), returnsNormally);
    expect(() => UserSignService(key: 'invalid-short'), throwsStateError);

    final encrypted = ActivityQrCipher().encrypt('{"activityId":1}');
    expect(ActivityQrCipher().decrypt(encrypted), '{"activityId":1}');
    expect(() => ActivityQrCipher(key: 'invalid-short'), throwsStateError);
  });

  test('UpdateCheckService returns unavailable without network when unconfigured', () async {
    var requested = false;
    final dio = Dio()
      ..httpClientAdapter = StubAdapter((_) {
        requested = true;
        return jsonResponse({'versionName': '9.9.9'});
      });
    addTearDown(dio.close);

    final unconfigured = await UpdateCheckService(
      dio: dio,
      endpoint: '',
      signKey: '',
    ).check(currentVersion: '1.26.11+126111');
    expect(unconfigured.status, UpdateCheckStatus.unavailable);
    expect(unconfigured.message, '更新服务尚未配置');
    expect(requested, isFalse);

    final missingKey = await UpdateCheckService(
      dio: dio,
      endpoint: 'https://updates.example.invalid',
      signKey: '',
    ).check(currentVersion: '1.26.11+126111');
    expect(missingKey.status, UpdateCheckStatus.unavailable);
    expect(missingKey.message, '更新服务尚未配置');
    expect(requested, isFalse);
  });

  testWidgets('AboutPage hides contact email when empty and opens mailto when set', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const AboutPage(contactEmail: ''),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('关于我们'));
    await tester.pumpAndSettle();

    expect(
      find.text('如需反馈问题或建议，请前往开源项目仓库提交 Issue。'),
      findsOneWidget,
    );
    expect(find.textContaining('联系邮箱：'), findsNothing);
    await tester.tap(find.text('知道了'));
    await tester.pumpAndSettle();

    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    final launchedUrls = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'canLaunch') return true;
          if (call.method == 'launch' || call.method == 'launchUrl') {
            final args = call.arguments as Map?;
            final url = args?['url'] as String?;
            if (url != null) launchedUrls.add(url);
            return true;
          }
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const AboutPage(contactEmail: 'maintainer@example.com'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('关于我们'));
    await tester.pumpAndSettle();

    final emailFinder = find.textContaining('maintainer@example.com');
    expect(emailFinder, findsOneWidget);
    await tester.tap(emailFinder);
    await tester.pumpAndSettle();
    expect(launchedUrls, ['mailto:maintainer@example.com']);
  });

  testWidgets('PrivacyPolicyPage switches contact guidance based on CONTACT_EMAIL', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const PrivacyPolicyPage(contactEmail: ''),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('通过项目开源仓库联系开发者'), findsOneWidget);
    expect(find.textContaining('联系邮箱：'), findsNothing);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const PrivacyPolicyPage(contactEmail: 'maintainer@example.com'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('隐私问题联系邮箱：maintainer@example.com'),
      findsOneWidget,
    );
  });
}
