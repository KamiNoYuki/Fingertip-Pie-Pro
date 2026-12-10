import 'dart:async';

import 'package:dio/dio.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/features/auth/data/repositories/openid_guide_repository.dart';
import 'package:fingertip_pie/features/auth/presentation/pages/openid_guide_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/stub_adapter.dart';

ResponseBody _markdown(String text) => ResponseBody.fromString(
  text,
  200,
  headers: {
    Headers.contentTypeHeader: ['text/markdown; charset=utf-8'],
  },
);

void main() {
  test(
    'reuse a fresh copy, refresh and fall back to the last success offline',
    () async {
      var requests = 0;
      var offline = false;
      var invalid = false;
      final dio = Dio()
        ..httpClientAdapter = StubAdapter((request) {
          requests++;
          expect(request.uri, OpenIdGuideRepository.source);
          expect(request.extra['requiresAuth'], isFalse);
          expect(request.extra['omitActivityUserSign'], isTrue);
          expect(request.followRedirects, isFalse);
          if (offline) {
            throw DioException(
              requestOptions: request,
              type: DioExceptionType.connectionError,
            );
          }
          return _markdown(invalid ? '' : '# 版本 $requests');
        });
      addTearDown(() => dio.close(force: true));
      final repository = OpenIdGuideRepository(dio);
      expect((await repository.load()).markdown, '# 版本 1');
      expect((await repository.load()).markdown, '# 版本 1');
      expect(requests, 1);
      expect((await repository.load(force: true)).markdown, '# 版本 2');
      invalid = true;
      expect((await repository.load(force: true)).markdown, '# 版本 2');
      offline = true;
      final cached = await repository.load(force: true);
      expect(cached.markdown, '# 版本 2');
      expect(cached.showingSavedCopy, isTrue);
    },
  );

  testWidgets('load, show offline error, retry and render Markdown', (
    tester,
  ) async {
    final pending = Completer<void>();
    var attempts = 0;
    final dio = Dio()
      ..httpClientAdapter = StubAdapter((request) async {
        if (attempts++ == 0) {
          await pending.future;
          throw DioException(
            requestOptions: request,
            type: DioExceptionType.connectionError,
          );
        }
        return _markdown(
          '# 教程标题\n\n1. 打开应用\n\n[帮助](./help)\n\n```\n示例\n```\n\n![示意图](http://example.com/image.png)',
        );
      });
    addTearDown(() => dio.close(force: true));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          openIdGuideRepositoryProvider.overrideWithValue(
            OpenIdGuideRepository(dio),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const OpenIdGuidePage(),
        ),
      ),
    );
    await tester.pump();
    final refresh = find.byWidgetPredicate(
      (widget) => widget is IconButton && widget.tooltip == '刷新教程',
    );
    expect(tester.widget<IconButton>(refresh).onPressed, isNull);
    pending.complete();
    await tester.pumpAndSettle();
    expect(find.text('教程暂时无法加载'), findsOneWidget);
    await tester.tap(refresh);
    await tester.pumpAndSettle();
    for (final text in ['教程标题', '打开应用', '帮助', '图片加载失败 · 示意图']) {
      expect(find.text(text, findRichText: true), findsOneWidget);
    }
    expect(find.textContaining('示例', findRichText: true), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
