import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingertip_pie/app/providers/core_providers.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/network/dio_client.dart';
import 'package:fingertip_pie/core/storage/token_storage.dart';
import 'package:fingertip_pie/features/activity/data/models/sign_out_evaluation_rule.dart';
import 'package:fingertip_pie/features/activity/data/repositories/activity_repository.dart';
import 'package:fingertip_pie/features/activity/domain/activity_sign_out.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_sign_out_provider.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';

import 'support/stub_adapter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SignOutEvaluationRuleQuery full() => SignOutEvaluationRuleQuery(
    activityId: 1,
    signId: 2,
    latitude: '',
    longitude: '',
    isEnrolled: 0,
    fileUrl: '',
    fileName: '',
    type: 1,
    isSignOuted: 0,
    checkOutType: 1,
  );
  final rating = SignOutEvaluationRule.fromJson({
    'id': 57,
    'itemName': '评价',
    'type': 1,
    'plate': 1,
    'schoolId': 6,
  });
  final text = SignOutEvaluationRule.fromJson({
    'id': 58,
    'itemName': '留言',
    'type': 2,
  });
  SignOutSubmission request() => SignOutSubmission(
    query: full(),
    answers: [
      SignOutAnswer(rule: rating, star: 4),
      SignOutAnswer(rule: text, content: '建议'),
    ],
  );

  test('submission uses explicit context and sample-backed item mapping', () {
    final body = request().toJson();
    expect(body, {
      'latitude': '',
      'longitude': '',
      'isEnrolled': 0,
      'fileUrl': '',
      'fileName': '',
      'activityId': '1',
      'signId': '2',
      'type': 1,
      'isSignOuted': 0,
      'checkOutType': 1,
      'itemList': [
        {
          'id': 57,
          'itemName': '评价',
          'type': 1,
          'plate': 1,
          'schoolId': 6,
          'star': 4,
          'itemId': 57,
        },
        {'id': 58, 'itemName': '留言', 'type': 2, 'content': '建议', 'itemId': 58},
      ],
    });
    expect(
      () => SignOutSubmission(
        query: SignOutEvaluationRuleQuery.preview(activityId: 1, signId: 2),
        answers: [],
      ),
      throwsArgumentError,
    );
    expect(
      () => SignOutSubmission(
        query: full(),
        answers: [
          SignOutAnswer(rule: rating),
          SignOutAnswer(rule: rating),
        ],
      ),
      throwsArgumentError,
    );
    expect(
      () => SignOutAnswer(rule: rating, content: '不匹配'),
      throwsArgumentError,
    );
    final unsupported = SignOutEvaluationRule.fromJson({
      'id': 9,
      'itemName': '其他',
      'type': 9,
    });
    expect(() => SignOutAnswer(rule: unsupported), throwsArgumentError);
  });

  test(
    'uncertain write and simultaneous calls never trigger a retry',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      const storage = TokenStorage(FlutterSecureStorage());
      await storage.saveToken(
        jwtToken: 'token',
        openId: 'open',
        littleOpenId: '',
      );
      final client = DioClient(storage);
      final started = Completer<void>();
      final reply = Completer<ResponseBody>();
      var calls = 0;
      client.dio.httpClientAdapter = StubAdapter((r) {
        calls++;
        expect(r.path, ApiEndpoints.signOutSave);
        expect(r.headers['Authorization'], 'Bearer token');
        expect(r.data, request().toJson());
        started.complete();
        return reply.future;
      });
      final container = ProviderContainer(
        overrides: [
          dioClientProvider.overrideWithValue(client),
          authProvider.overrideWithBuild(
            (_, _) async => const AuthSession(
              openId: 'open',
              littleOpenId: '',
              jwtToken: 'token',
            ),
          ),
        ],
      );
      addTearDown(() {
        container.dispose();
        client.close();
      });
      await container.read(authProvider.future);
      final runner = container.read(activitySignOutProvider.notifier);
      final first = runner.submit(request(), canSend: () => true);
      await started.future;
      expect(
        (await runner.submit(request(), canSend: () => true)).kind,
        SignOutSubmitKind.blocked,
      );
      reply.complete(jsonResponse({'code': 'unexpected'}));
      expect((await first).kind, SignOutSubmitKind.uncertain);
      expect(
        (await runner.submit(request(), canSend: () => true)).kind,
        SignOutSubmitKind.blocked,
      );
      expect(calls, 1);
    },
  );

  test(
    'guard rejection sends nothing and allows an explicit new attempt',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      const storage = TokenStorage(FlutterSecureStorage());
      await storage.saveToken(
        jwtToken: 'other',
        openId: 'open',
        littleOpenId: '',
      );
      final client = DioClient(storage);
      var calls = 0;
      client.dio.httpClientAdapter = StubAdapter((_) {
        calls++;
        return jsonResponse({'code': 0});
      });
      final container = ProviderContainer(
        overrides: [
          dioClientProvider.overrideWithValue(client),
          authProvider.overrideWithBuild(
            (_, _) async => const AuthSession(
              openId: 'open',
              littleOpenId: '',
              jwtToken: 'token',
            ),
          ),
        ],
      );
      addTearDown(() {
        container.dispose();
        client.close();
      });
      await container.read(authProvider.future);
      final runner = container.read(activitySignOutProvider.notifier);
      expect(
        (await runner.submit(request(), canSend: () => true)).kind,
        SignOutSubmitKind.blocked,
      );
      expect(calls, 0);
      await storage.saveToken(
        jwtToken: 'token',
        openId: 'open',
        littleOpenId: '',
      );
      expect(
        (await runner.submit(request(), canSend: () => true)).kind,
        SignOutSubmitKind.succeeded,
      );
      expect(
        (await runner.submit(request(), canSend: () => true)).kind,
        SignOutSubmitKind.blocked,
      );
      expect(calls, 1);
    },
  );

  test('business error and transport failure remain uncertain', () async {
    FlutterSecureStorage.setMockInitialValues({});
    const storage = TokenStorage(FlutterSecureStorage());
    await storage.saveToken(
      jwtToken: 'token',
      openId: 'open',
      littleOpenId: '',
    );
    final client = DioClient(storage);
    var calls = 0;
    client.dio.httpClientAdapter = StubAdapter((r) {
      calls++;
      if (calls == 1) return jsonResponse({'code': 12345, 'message': '服务端提示'});
      throw DioException(
        requestOptions: r,
        type: DioExceptionType.connectionTimeout,
      );
    });
    final repository = ActivityRepository(client.dio);
    final first = await repository.submitSignOut(
      request(),
      tokenGuard: (_) => true,
    );
    expect(first.kind, SignOutSubmitKind.uncertain);
    expect(first.message, '服务端提示');
    expect(
      (await repository.submitSignOut(request(), tokenGuard: (_) => true)).kind,
      SignOutSubmitKind.uncertain,
    );
    client.close();
  });

  test('logout during an in-flight success hides the old result but retains the guard', () async {
    FlutterSecureStorage.setMockInitialValues({});
    const storage = TokenStorage(FlutterSecureStorage());
    await storage.saveToken(
      jwtToken: 'token',
      openId: 'open',
      littleOpenId: '',
    );
    final client = DioClient(storage);
    final started = Completer<void>();
    final reply = Completer<ResponseBody>();
    client.dio.httpClientAdapter = StubAdapter((_) {
      started.complete();
      return reply.future;
    });
    final container = ProviderContainer(
      overrides: [
        dioClientProvider.overrideWithValue(client),
        authProvider.overrideWithBuild(
          (_, _) async => const AuthSession(
            openId: 'open',
            littleOpenId: '',
            jwtToken: 'token',
          ),
        ),
      ],
    );
    addTearDown(() {
      container.dispose();
      client.close();
    });
    await container.read(authProvider.future);
    final runner = container.read(activitySignOutProvider.notifier);
    final first = runner.submit(request(), canSend: () => true);
    await started.future;
    container.read(authProvider.notifier).invalidateSession('token');
    reply.complete(jsonResponse({'code': 0}));
    expect((await first).kind, SignOutSubmitKind.blocked);
    expect(
      container.read(activitySignOutProvider)[('open', 1, 2)],
      SignOutSubmitKind.succeeded,
    );
  });
}
