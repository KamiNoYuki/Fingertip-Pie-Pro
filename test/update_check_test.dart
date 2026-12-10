// U4 检测更新测试：签名（SIGNING_SPEC 测试向量）/ 服务映射 /
// 弹窗交互 / 关于页手动检测流程 / 进首页自动检测一次。
//
// 服务测试用纯 test()（批 5 教训：testWidgets 下 await 真实 Dio
// 调用会挂起）。弹窗与流程测试用有界 pump——检查过渡态含永不停的
// 转圈，不要用 pumpAndSettle。
//
// 注意：签名只用 SIGNING_SPEC 的公开测试向量密钥核对；真实密钥
// 只从 --dart-define 读，绝不出现在这里。

import 'dart:async';

import 'package:dio/dio.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/core/network/api_result.dart';
import 'package:fingertip_pie/core/services/update_check_service.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_page.dart';
import 'package:fingertip_pie/features/activity/data/repositories/activity_repository.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/activity_page.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_provider.dart';
import 'package:fingertip_pie/features/settings/presentation/pages/about_page.dart';
import 'package:fingertip_pie/shared/widgets/escape_pop.dart';
import 'package:fingertip_pie/shared/widgets/foundation/update_check_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'support/stub_adapter.dart';

// SIGNING_SPEC 的公开测试向量密钥（仅供测试，绝不是真实密钥）。
const _testSignKey = 'test-client-sign-key-0123456789abcdef';

const _updateResult = UpdateCheckResult(
  status: UpdateCheckStatus.updateAvailable,
  latestVersion: '0.2.0',
  latestVersionCode: 2,
  downloadUrl: 'https://example.invalid/app.apk',
  updateTitle: '新版来了',
  changelogItems: ['优化活动信息展示和浏览体验', '改进搜索与日程使用体验'],
);

const _upToDateResult = UpdateCheckResult(
  status: UpdateCheckStatus.upToDate,
  latestVersion: '0.2.0+2',
  latestVersionCode: 2,
);

/// check() 可控的桩服务（handler 决定每次检查的返回）。
class _FakeUpdateCheckService extends UpdateCheckService {
  _FakeUpdateCheckService({required this.handler});

  final Future<UpdateCheckResult> Function() handler;
  int calls = 0;
  String? checkedVersion;

  @override
  Future<UpdateCheckResult> check({required String currentVersion}) {
    calls++;
    checkedVersion = currentVersion;
    return handler();
  }
}

void main() {
  group('U4 签名（SIGNING_SPEC 测试向量）', () {
    test('SHA-256 与 HMAC-SHA256 测试向量', () {
      expect(
        UpdateCheckService.sha256Hex('{"question":"test"}'),
        'ff3abfdb630b6dc8e07eec797a732e60529242ea467e06604d29bf49ec7685a2',
      );
      expect(
        UpdateCheckService.sha256Hex(''),
        'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
      );
      expect(
        UpdateCheckService.sign(
          signKey: _testSignKey,
          method: 'POST',
          pathWithQuery: '/api/feedback',
          timestamp: 1731300000,
          nonce: 'testnonce123',
          body: '{"question":"test"}',
        ),
        'ab4421a040cefd290ca8ce68c5063db14cff322597647ffe316d6fdb1dbb2bc6',
      );
    });

    test('平台映射', () {
      expect(UpdateCheckService.platformFor(TargetPlatform.android), 'android');
      expect(UpdateCheckService.platformFor(TargetPlatform.iOS), 'ios');
      expect(UpdateCheckService.platformFor(TargetPlatform.windows), 'windows');
      expect(UpdateCheckService.platformFor(TargetPlatform.macOS), 'macos');
      expect(UpdateCheckService.platformFor(TargetPlatform.linux), 'linux');
      expect(UpdateCheckService.platformFor(TargetPlatform.fuchsia), 'android');
    });

    test('Nonce 是 32 位 hex', () {
      final nonce = UpdateCheckService.newNonce();
      expect(RegExp(r'^[0-9a-f]{32}$').hasMatch(nonce), isTrue);
      expect(UpdateCheckService.newNonce() == nonce, isFalse);
    });

    test('请求头签名与 Worker 验签口径一致', () async {
      RequestOptions? captured;
      final dio = Dio();
      dio.httpClientAdapter = StubAdapter((request) async {
        captured = request;
        return jsonResponse({'versionName': '0.2.0', 'versionCode': 2});
      });
      final result = await UpdateCheckService(
        dio: dio,
        endpoint: 'https://example.invalid',
        signKey: _testSignKey,
      ).check(currentVersion: '0.1.0+1');
      expect(result.status, UpdateCheckStatus.updateAvailable);

      final options = captured!;
      expect(options.uri.path, '/api/version');
      expect(options.uri.queryParameters['appName'], '指尖派Pro');
      expect(options.uri.queryParameters['platform'], 'android');
      final ts = options.headers['X-Sign-Timestamp'] as String;
      final nonce = options.headers['X-Sign-Nonce'] as String;
      final signature = options.headers['X-Signature'] as String;
      final timestamp = int.tryParse(ts);
      expect(timestamp, isNotNull);
      // 时间戳在 300 秒窗口内。
      final nowSeconds = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      expect((nowSeconds - timestamp!).abs() <= 300, isTrue);
      expect(RegExp(r'^[A-Za-z0-9_-]{8,64}$').hasMatch(nonce), isTrue);
      expect(RegExp(r'^[0-9a-f]{64}$').hasMatch(signature), isTrue);
      // 按 Worker 口径（方法 + pathname + search + 时间戳 + Nonce +
      // 空 body 的 SHA-256）重算签名，必须一致。
      expect(
        UpdateCheckService.sign(
          signKey: _testSignKey,
          method: 'GET',
          pathWithQuery: '${options.uri.path}?${options.uri.query}',
          timestamp: timestamp,
          nonce: nonce,
        ),
        signature,
      );
    });
  });

  group('U4 更新弹窗', () {
    Future<void> pumpDialog(
      WidgetTester tester,
      UpdateCheckResult result, {
      VoidCallback? onRetry,
      Future<UpdateCheckResult> Function()? onRecheck,
      Future<bool> Function(String url)? onOpenUrl,
      List<String>? openedUrls,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(body: SizedBox()),
        ),
      );
      unawaited(
        showUpdateResultDialog(
          tester.element(find.byType(Scaffold)),
          result: result,
          currentVersion: '0.2.0+2',
          onRetry: onRetry,
          onRecheck: onRecheck,
          onOpenUrl:
              onOpenUrl ??
              (openedUrls == null
                  ? null
                  : (url) async {
                      openedUrls.add(url);
                      return true;
                    }),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    testWidgets('有新版：真实数据展示，稍后再说/× 可关闭', (tester) async {
      final opened = <String>[];
      await pumpDialog(tester, _updateResult, openedUrls: opened);
      expect(find.text('发现新版本'), findsOneWidget);
      expect(find.text('指尖派 Pro 有新版本可以体验'), findsOneWidget);
      expect(find.text('NEW UPDATE'), findsOneWidget);
      // 真实版本号与真实更新内容，无演示文案。
      expect(find.text('0.2.0+2'), findsOneWidget);
      expect(find.text('0.2.0'), findsOneWidget);
      expect(find.text('优化活动信息展示和浏览体验'), findsOneWidget);
      expect(find.text('改进搜索与日程使用体验'), findsOneWidget);
      expect(find.textContaining('示例'), findsNothing);
      expect(find.textContaining('原型演示'), findsNothing);
      // 点「立即更新」：弹框先关，再走下载跳转。
      await tester.tap(find.byKey(const Key('updateDialogUpdate')));
      // 弹窗退出有约 150ms 的离场动画：先 pump 一帧让点按生效、离场
      // 动画起播，再 pump 300ms 让动画走完、路由真正离树。
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('发现新版本'), findsNothing);
      expect(opened, ['https://example.invalid/app.apk']);

      await pumpDialog(tester, _updateResult, openedUrls: opened);
      await tester.tap(find.byKey(const Key('updateDialogLater')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('发现新版本'), findsNothing);

      await pumpDialog(tester, _updateResult, openedUrls: opened);
      await tester.tap(find.byKey(const Key('updateDialogClose')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('发现新版本'), findsNothing);
    });

    for (final url in [null, 'http://example.test/app.apk', 'bad address']) {
      testWidgets('强制更新无有效下载地址时可重新验证 $url', (tester) async {
        await pumpDialog(
          tester,
          UpdateCheckResult(
            status: UpdateCheckStatus.updateAvailable,
            latestVersion: '0.3.0',
            force: true,
            downloadUrl: url,
          ),
          onRecheck: () async =>
              const UpdateCheckResult(status: UpdateCheckStatus.upToDate),
        );
        expect(find.text('下载地址暂不可用，请重新检查。'), findsOneWidget);
        expect(
          tester
              .widget<TextButton>(find.widgetWithText(TextButton, '立即更新'))
              .onPressed,
          isNull,
        );
        await tester.binding.handlePopRoute();
        await tester.pump();
        expect(find.text('发现新版本'), findsOneWidget);
        await tester.tap(find.byKey(const Key('updateDialogForcedRetry')));
        await tester.pumpAndSettle();
        expect(find.text('发现新版本'), findsNothing);
      });
    }

    testWidgets('强制更新跳转失败及返回后都保留更新要求', (tester) async {
      var attempts = 0;
      await pumpDialog(
        tester,
        const UpdateCheckResult(
          status: UpdateCheckStatus.updateAvailable,
          latestVersion: '0.3.0',
          force: true,
          downloadUrl: 'https://example.test/app.apk',
        ),
        onOpenUrl: (_) async => ++attempts > 1,
        onRecheck: () async =>
            const UpdateCheckResult(status: UpdateCheckStatus.unavailable),
      );
      final update = find.byKey(const Key('updateDialogUpdate'));
      await tester.tap(update);
      await tester.pumpAndSettle();
      expect(find.text('无法打开下载链接。'), findsOneWidget);
      await tester.tap(update);
      await tester.pumpAndSettle();
      expect(find.text('安装完成后重新启动应用。'), findsOneWidget);
      await tester.tap(find.byKey(const Key('updateDialogForcedRetry')));
      await tester.pumpAndSettle();
      expect(find.text('检查失败，请稍后重试。'), findsOneWidget);
      expect(find.text('发现新版本'), findsOneWidget);
    });

    testWidgets('有新版无下载地址时「立即更新」不可点', (tester) async {
      const noUrl = UpdateCheckResult(
        status: UpdateCheckStatus.updateAvailable,
        latestVersion: '0.2.0',
        latestVersionCode: 2,
      );
      await pumpDialog(tester, noUrl);
      await tester.tap(find.byKey(const Key('updateDialogUpdate')));
      await tester.pump();
      expect(find.text('发现新版本'), findsOneWidget);
    });

    testWidgets('按钮按原型配色：主按钮 #c77a19，次按钮浅灰边 + 深色字', (tester) async {
      await pumpDialog(tester, _updateResult);
      // 主按钮「立即更新」：原型 .vu-primary #c77a19 实底白字。
      final primary = tester.widget<TextButton>(
        find.widgetWithText(TextButton, '立即更新'),
      );
      expect(
        primary.style?.backgroundColor?.resolve({}),
        const Color(0xFFC77A19),
      );
      expect(primary.style?.foregroundColor?.resolve({}), Colors.white);
      // 次按钮「稍后再说」：原型 .vu-secondary 浅灰边 #eee6db + 深色字。
      // 之前是金边 #dda356 + 棕金字 #9a590b（详情页共用按钮的样式），已改掉。
      final secondary = tester.widget<TextButton>(
        find.widgetWithText(TextButton, '稍后再说'),
      );
      expect(
        secondary.style?.side?.resolve({})?.color,
        const Color(0xFFEEE6DB),
      );
      expect(
        secondary.style?.foregroundColor?.resolve({}),
        const Color(0xFF302C28),
      );
      // 右上角 ×：原型 .vu-close 34px 圆形软底（背景 extraSoft）。
      final close = tester.widget<IconButton>(
        find.byKey(const Key('updateDialogClose')),
      );
      expect(
        close.style?.backgroundColor?.resolve({}),
        const Color(0xFFFBF0E3),
      );
    });

    testWidgets('无更新内容时不写示例条目凑数', (tester) async {
      const bare = UpdateCheckResult(
        status: UpdateCheckStatus.updateAvailable,
        latestVersion: '0.2.0',
        latestVersionCode: 2,
        downloadUrl: 'https://example.invalid/app.apk',
      );
      await pumpDialog(tester, bare);
      expect(find.text('本次更新'), findsNothing);
      const withTitle = UpdateCheckResult(
        status: UpdateCheckStatus.updateAvailable,
        latestVersion: '0.2.0',
        latestVersionCode: 2,
        downloadUrl: 'https://example.invalid/app.apk',
        updateTitle: '本次更新只有标题',
      );
      await tester.tap(find.byKey(const Key('updateDialogLater')));
      await tester.pump();
      await pumpDialog(tester, withTitle);
      expect(find.text('本次更新'), findsOneWidget);
      expect(find.text('本次更新只有标题'), findsOneWidget);
    });

    testWidgets('已是最新：单行当前版本，「知道了」关闭', (tester) async {
      await pumpDialog(tester, _upToDateResult);
      expect(find.text('已是最新版本'), findsOneWidget);
      expect(find.text('当前已是最新版本，无需更新'), findsOneWidget);
      // 原型 .vu-current：左右两端一行，左边 11px 标签、右边 13px 版本号。
      expect(find.text('当前版本'), findsOneWidget);
      expect(find.text('0.2.0+2'), findsOneWidget);
      expect(find.byKey(const Key('updateDialogOk')), findsOneWidget);
      await tester.tap(find.byKey(const Key('updateDialogOk')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('已是最新版本'), findsNothing);
    });

    testWidgets('检查失败：「取消」关闭，「重新检查」回调', (tester) async {
      var retried = 0;
      const failed = UpdateCheckResult(
        status: UpdateCheckStatus.unavailable,
        message: '检查失败，请稍后再试。',
      );
      await pumpDialog(tester, failed, onRetry: () => retried++);
      expect(find.text('检查更新失败'), findsOneWidget);
      expect(find.text('检查失败，请稍后再试。'), findsOneWidget);
      await tester.tap(find.byKey(const Key('updateDialogRetry')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(retried, 1);
      expect(find.text('检查更新失败'), findsNothing);

      await pumpDialog(tester, failed, onRetry: () => retried++);
      await tester.tap(find.byKey(const Key('updateDialogCancel')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(retried, 1);
      expect(find.text('检查更新失败'), findsNothing);
    });

    testWidgets('强制更新：无 ×、无「稍后再说」，遮罩点不掉', (tester) async {
      const forced = UpdateCheckResult(
        status: UpdateCheckStatus.updateAvailable,
        latestVersion: '0.2.0',
        latestVersionCode: 2,
        downloadUrl: 'https://example.invalid/app.apk',
        force: true,
      );
      await pumpDialog(tester, forced);
      expect(find.text('发现新版本'), findsOneWidget);
      expect(find.byKey(const Key('updateDialogClose')), findsNothing);
      expect(find.byKey(const Key('updateDialogLater')), findsNothing);
      expect(find.byKey(const Key('updateDialogUpdate')), findsOneWidget);
      // 强制弹窗不包 EscapePop，PopScope 在 Dialog 外层（祖先），
      // canPop 为 false。
      expect(find.byType(EscapePop), findsNothing);
      final popScope = find.ancestor(
        of: find.byType(Dialog),
        matching: find.byType(PopScope),
      );
      expect(popScope, findsOneWidget);
      expect(tester.widget<PopScope>(popScope).canPop, isFalse);
      // 点遮罩（弹窗外）关不掉。
      await tester.tapAt(const Offset(10, 10));
      await tester.pump();
      expect(find.text('发现新版本'), findsOneWidget);
    });

    testWidgets('普通更新：点遮罩可关闭', (tester) async {
      await pumpDialog(tester, _updateResult);
      expect(find.byType(EscapePop), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('发现新版本'), findsNothing);
    });

    testWidgets('正在检查态：只有标题、副标题、转圈与 ×', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(body: SizedBox()),
        ),
      );
      unawaited(
        showUpdateCheckingDialog(tester.element(find.byType(Scaffold))),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('正在检查更新'), findsOneWidget);
      expect(find.text('请稍候，正在查询版本信息'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byKey(const Key('updateDialogClose')), findsOneWidget);
      await tester.tap(find.byKey(const Key('updateDialogClose')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('正在检查更新'), findsNothing);
    });
  });

  group('U4 关于页手动检测', () {
    Future<void> pumpAbout(
      WidgetTester tester,
      UpdateCheckService service,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: AboutPage(updateCheckService: service),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> tapCheck(WidgetTester tester) async {
      await tester.tap(find.text('检测更新'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
    }

    testWidgets('关于页显示并比较安装包版本', (tester) async {
      PackageInfo.setMockInitialValues(
        appName: '指尖派Pro',
        packageName: 'com.sho.fingertip.pie.pro',
        version: '4.2.0',
        buildNumber: '29',
        buildSignature: '',
      );
      final service = _FakeUpdateCheckService(
        handler: () async => _upToDateResult,
      );
      await pumpAbout(tester, service);
      await tester.pumpAndSettle();
      expect(find.text('版本 4.2.0+29'), findsOneWidget);
      await tapCheck(tester);
      await tester.pumpAndSettle();
      expect(service.checkedVersion, '4.2.0+29');
    });

    testWidgets('有新版：过渡态 → 发现新版本弹窗', (tester) async {
      final completer = Completer<UpdateCheckResult>();
      final service = _FakeUpdateCheckService(handler: () => completer.future);
      await pumpAbout(tester, service);
      await tapCheck(tester);
      expect(find.text('正在检查更新'), findsOneWidget);
      completer.complete(_updateResult);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('正在检查更新'), findsNothing);
      expect(find.text('发现新版本'), findsOneWidget);
      expect(find.text('0.2.0'), findsOneWidget);
      expect(service.calls, 1);
      await tester.tap(find.byKey(const Key('updateDialogLater')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('发现新版本'), findsNothing);
    });

    testWidgets('检查中关掉过渡态：结果回来也不弹', (tester) async {
      final completer = Completer<UpdateCheckResult>();
      final service = _FakeUpdateCheckService(handler: () => completer.future);
      await pumpAbout(tester, service);
      await tapCheck(tester);
      expect(find.text('正在检查更新'), findsOneWidget);
      await tester.tap(find.byKey(const Key('updateDialogClose')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('正在检查更新'), findsNothing);
      completer.complete(_updateResult);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('发现新版本'), findsNothing);
    });

    testWidgets('已是最新：弹「已是最新版本」弹窗', (tester) async {
      final service = _FakeUpdateCheckService(
        handler: () async => _upToDateResult,
      );
      await pumpAbout(tester, service);
      await tapCheck(tester);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('已是最新版本'), findsOneWidget);
    });

    testWidgets('检查失败：弹失败弹窗，重新检查重跑一次', (tester) async {
      const failed = UpdateCheckResult(
        status: UpdateCheckStatus.unavailable,
        message: '检查失败，请稍后再试。',
      );
      final results = [failed, _updateResult];
      var index = 0;
      final service = _FakeUpdateCheckService(
        handler: () async => results[index++],
      );
      await pumpAbout(tester, service);
      await tapCheck(tester);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('检查更新失败'), findsOneWidget);
      await tester.tap(find.byKey(const Key('updateDialogRetry')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('发现新版本'), findsOneWidget);
      expect(service.calls, 2);
    });
  });

  group('U4 进首页自动检测', () {
    Future<void> pumpActivity(
      WidgetTester tester,
      ProviderContainer container,
      UpdateCheckService service,
    ) async {
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            home: ActivityPage(updateCheckService: service),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
    }

    ProviderContainer activityContainer() => ProviderContainer(
      overrides: [
        activityPageProvider.overrideWith(
          (ref, query) async => const ActivityPageResult(
            records: [],
            current: 1,
            pages: 1,
            total: 0,
          ),
        ),
        activityRepositoryProvider.overrideWithValue(
          _TestActivityRepository(
            nextPage: const ActivityPageResult(
              records: [],
              current: 1,
              pages: 1,
              total: 0,
            ),
          ),
        ),
      ],
    );

    testWidgets('有新版只自动弹一次，第二进不再弹', (tester) async {
      final container = activityContainer();
      addTearDown(container.dispose);
      final service = _FakeUpdateCheckService(
        handler: () async => _updateResult,
      );
      await pumpActivity(tester, container, service);
      expect(find.text('发现新版本'), findsOneWidget);
      expect(service.calls, 1);
      await tester.tap(find.byKey(const Key('updateDialogLater')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('发现新版本'), findsNothing);
      // 同一进程容器内再进一次广场：开关已置位，不再自动检测。
      await pumpActivity(tester, container, service);
      expect(find.text('发现新版本'), findsNothing);
      expect(service.calls, 1);
    });

    testWidgets('已是最新时静默不弹', (tester) async {
      final container = activityContainer();
      addTearDown(container.dispose);
      final service = _FakeUpdateCheckService(
        handler: () async => _upToDateResult,
      );
      await pumpActivity(tester, container, service);
      expect(find.text('发现新版本'), findsNothing);
      expect(find.text('已是最新版本'), findsNothing);
      expect(service.calls, 1);
    });
  });
}

class _TestActivityRepository extends ActivityRepository {
  _TestActivityRepository({required this.nextPage}) : super(Dio());

  final ActivityPageResult nextPage;

  @override
  Future<ApiResult<ActivityPageResult>> fetchActivityPage({
    required ActivityQuery query,
    int current = 1,
  }) async {
    return ApiResult.success(nextPage);
  }
}
