import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fingertip_pie/core/network/api_result.dart';
import 'package:fingertip_pie/core/storage/token_storage.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/data/models/saved_login_identity.dart';
import 'package:fingertip_pie/features/auth/data/repositories/auth_repository.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/profile/data/models/user_model.dart';
import 'package:fingertip_pie/features/profile/data/repositories/user_repository.dart';
import 'package:fingertip_pie/features/profile/presentation/providers/user_provider.dart';

import 'support/stub_adapter.dart';

class SessionAuth extends Auth {
  @override
  Future<AuthSession?> build() async => const AuthSession(
    openId: 'open',
    littleOpenId: 'little',
    jwtToken: 'old-token',
  );

  void replace(AuthSession? session) => state = AsyncData(session);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Dio dio;
  late SharedPreferences preferences;
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
    dio = Dio(BaseOptions(baseUrl: 'https://example.test'));
  });
  tearDown(() => dio.close(force: true));

  test(
    'remembered identity restoration cannot delay clearing the active session',
    () async {
      const storage = TokenStorage(FlutterSecureStorage());
      await storage.saveToken(
        jwtToken: 'old-token',
        openId: 'open',
        littleOpenId: 'little',
      );
      final identityRead = Completer<SavedLoginIdentity?>();
      final container = ProviderContainer(
        overrides: [
          authProvider.overrideWith(SessionAuth.new),
          authRepositoryProvider.overrideWithValue(
            AuthRepository(dio, storage),
          ),
          savedLoginIdentityProvider.overrideWith((ref) => identityRead.future),
        ],
      );
      addTearDown(container.dispose);
      final subscription = container.listen(
        savedLoginIdentityProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);
      await container.read(authProvider.future);

      await container
          .read(authProvider.notifier)
          .logout()
          .timeout(const Duration(seconds: 1));

      expect(container.read(authProvider).asData?.value, isNull);
      expect(await storage.getToken(), isNull);
      identityRead.complete(null);
    },
  );

  test(
    'a matching cache stays visible through a failed refresh and can be updated',
    () async {
      final repository = UserRepository(dio, preferences);
      await repository.saveCached(
        const UserModel(openId: 'open', name: '缓存资料'),
        cacheIdentity: 'open',
      );
      final started = Completer<void>();
      final response = Completer<ResponseBody>();
      var requests = 0;
      dio.httpClientAdapter = StubAdapter((_) {
        requests++;
        if (requests == 1) {
          started.complete();
          return response.future;
        }
        return jsonResponse({
          'code': 0,
          'data': {'id': 1, 'userId': 1001, 'openId': 'open', 'name': '最新资料'},
        });
      });
      final container = ProviderContainer(
        overrides: [
          authProvider.overrideWith(SessionAuth.new),
          userRepositoryProvider.overrideWith((ref) async => repository),
        ],
      );
      addTearDown(container.dispose);
      expect(
        (await container.read(currentUserProvider.future))?.name,
        '缓存资料',
      );
      await started.future;
      final notifier = container.read(currentUserProvider.notifier);
      final refreshed = notifier.refresh();
      response.complete(jsonResponse({'code': 500, 'message': '暂时不可用'}));
      await refreshed;
      expect(requests, 1);
      expect(container.read(currentUserProvider).asData?.value?.name, '缓存资料');
      await notifier.refresh(force: true);
      expect(requests, 2);
      expect(container.read(currentUserProvider).asData?.value?.name, '最新资料');
      expect(
        (await repository.loadCached(cacheIdentity: 'open'))?.name,
        '最新资料',
      );
    },
  );

  test(
    'mismatched cached and live users cannot be exposed under another identity',
    () async {
      final repository = UserRepository(dio, preferences);
      await preferences.setString(
        'cached_current_user:new-open',
        jsonEncode(const UserModel(openId: 'old-open', name: '旧用户').toJson()),
      );
      expect(await repository.loadCached(cacheIdentity: 'new-open'), isNull);
      expect(preferences.containsKey('cached_current_user:new-open'), isFalse);
      dio.httpClientAdapter = StubAdapter(
        (_) => jsonResponse({
          'code': 0,
          'data': {'id': 1, 'userId': 1001, 'openId': 'old-open'},
        }),
      );
      expect(
        await repository.fetchCurrentUser(cacheIdentity: 'new-open'),
        isA<Failure<UserModel>>(),
      );
      expect(preferences.containsKey('cached_current_user:new-open'), isFalse);
    },
  );

  for (final nextOpen in ['open', 'new-open']) {
    test(
      'a refresh from the old login cannot overwrite the next session: $nextOpen',
      () async {
        final pending = Completer<ResponseBody>();
        final started = Completer<void>();
        var requests = 0;
        dio.httpClientAdapter = StubAdapter((_) {
          requests++;
          if (requests == 2) {
            started.complete();
            return pending.future;
          }
          return jsonResponse({
            'code': 0,
            'data': {
              'id': 1,
              'userId': 1001,
              'openId': requests == 1 ? 'open' : nextOpen,
              'name': requests == 1 ? '旧会话' : '新会话',
            },
          });
        });
        final container = ProviderContainer(
          overrides: [
            authProvider.overrideWith(SessionAuth.new),
            authRepositoryProvider.overrideWithValue(
              AuthRepository(dio, const TokenStorage(FlutterSecureStorage())),
            ),
            userRepositoryProvider.overrideWith(
              (ref) async => UserRepository(dio, preferences),
            ),
          ],
        );
        addTearDown(container.dispose);
        final subscription = container.listen(currentUserProvider, (_, _) {});
        addTearDown(subscription.close);
        await container.read(authProvider.future);
        expect((await container.read(currentUserProvider.future))?.name, '旧会话');
        final refresh = container
            .read(currentUserProvider.notifier)
            .refresh(force: true);
        await started.future;
        await container.read(authProvider.notifier).logout();
        expect(await container.read(currentUserProvider.future), isNull);
        expect(container.read(userProvider), isNull);

        // Avoid the intentionally retained profile cache to observe the new fetch.
        await preferences.remove('cached_current_user:$nextOpen');
        (container.read(authProvider.notifier) as SessionAuth).replace(
          AuthSession(
            openId: nextOpen,
            littleOpenId: 'new-little',
            jwtToken: 'new-token',
          ),
        );
        expect((await container.read(currentUserProvider.future))?.name, '新会话');
        pending.complete(
          jsonResponse({
            'code': 0,
            'data': {
              'id': 1,
              'userId': 1001,
              'openId': 'open',
              'name': '迟到的旧资料',
            },
          }),
        );
        await refresh;
        await Future<void>.delayed(Duration.zero);
        expect(container.read(currentUserProvider).asData?.value?.name, '新会话');
        expect(container.read(userProvider)?.openId, nextOpen);
        final repository = UserRepository(dio, preferences);
        expect(
          (await repository.loadCached(cacheIdentity: nextOpen))?.name,
          '新会话',
        );
        if (nextOpen != 'open') {
          expect(
            (await repository.loadCached(cacheIdentity: 'open'))?.name,
            '旧会话',
          );
        }
      },
    );
  }
}
