import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/network/api_result.dart';
import 'package:fingertip_pie/features/activity/data/models/activity.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_detail_metadata.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_detail_snapshot.dart';
import 'package:fingertip_pie/features/activity/data/models/enrollment_info.dart';
import 'package:fingertip_pie/features/activity/data/models/cancellation_check.dart';
import 'package:fingertip_pie/features/activity/domain/activity_registration_choices.dart';
import 'package:fingertip_pie/features/activity/domain/activity_registration_draft.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/activity_detail_page.dart';
import 'package:fingertip_pie/features/activity/data/repositories/activity_repository.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_registration_draft_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_registration_runner.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/profile/data/models/user_model.dart';
import 'package:fingertip_pie/features/profile/presentation/providers/user_provider.dart';

import 'support/stub_adapter.dart';

class AuditCurrentUser extends CurrentUser {
  @override
  Future<UserModel?> build() async => const UserModel(userId: 1001, sex: 1);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  for (final automatic in [false, true]) {
    for (final scenario in [
      'observer-male',
      'observer-female',
      'observer-no-sex',
      'participant-male',
      'participant-female',
      'participant-no-sex',
      'team-zero',
      'team-valid',
    ]) {
      test('enrollment contract: $scenario automatic=$automatic', () async {
        final role = scenario.startsWith('observer') ? 3 : 2;
        final way = scenario.startsWith('team') ? 2 : 1;
        final user = UserModel(
          userId: 1001,
          sex: scenario.endsWith('no-sex')
              ? null
              : scenario.endsWith('female')
              ? 2
              : 1,
        );
        Map<String, dynamic>? submitted;
        final dio = Dio();
        addTearDown(dio.close);
        dio.httpClientAdapter = StubAdapter((request) {
          switch (request.path) {
            case ApiEndpoints.enrollType:
              return jsonResponse({
                'code': 0,
                'message': '成功',
                'data': {
                  'countNumber': 10,
                  'attendNumber': 10,
                  'viewNumber': 10,
                  'teamNumber': 3,
                  'teamTotalNumber': 10,
                  'maleNumber': 10,
                  'femaleNumber': 10,
                  'plate': 1,
                  'ruleVoList': [
                    {
                      'role': role,
                      'type': way,
                      if (way == 2)
                        'teamSize': scenario == 'team-valid' ? 5 : 0,
                      if (way == 2) 'totalNumber': 2,
                    },
                  ],
                },
              });
            case ApiEndpoints.teamList:
              return jsonResponse({
                'code': 0,
                'message': '成功',
                'data': {
                  'records': [
                    {
                      'teamId': 10,
                      'name': 'audit',
                      'memberNum': 3,
                      'boysNum': 2,
                      'girlsNum': 1,
                      'captainId': 1001,
                    },
                  ],
                },
              });
            case ApiEndpoints.teamVerifyScope:
              return jsonResponse({'code': 0, 'message': '成功', 'data': []});
            case ApiEndpoints.verifyEnroll:
              return jsonResponse({
                'code': 0,
                'message': '成功',
                'data': {'roleName': role == 2 ? '参加者' : '观摩者'},
              });
            case ApiEndpoints.confirmEnroll:
              submitted = Map<String, dynamic>.from(request.data as Map);
              return jsonResponse({'code': 0, 'message': '成功', 'data': '报名成功'});
            default:
              fail('unexpected request ${request.path}');
          }
        });
        final now = DateTime(2026, 10, 22, 10);
        final snapshot = ActivityDetailSnapshot(
          activity: Activity(
            id: '123',
            title: 'audit',
            location: '',
            category: '',
            plate: 1,
            status: 4,
            statusName: '待开始',
            startsAt: now.add(const Duration(days: 1)),
            enrollBeginAt: now.subtract(const Duration(hours: 1)),
            enrollEndAt: now.add(const Duration(hours: 1)),
            totalNumber: 20,
            applicantsNumber: 1,
            enrollmentRules: [ActivityRoleRule(role: role, type: way)],
          ),
          enrollment: const EnrollmentInfo(isEnroll: true, statusName: '未报名'),
        );
        final container = ProviderContainer(
          overrides: [
            authProvider.overrideWithBuild(
              (_, _) async => const AuthSession(
                openId: 'audit',
                littleOpenId: '',
                jwtToken: 'stub',
              ),
            ),
            currentUserProvider.overrideWith(AuditCurrentUser.new),
            activityRepositoryProvider.overrideWithValue(
              ActivityRepository(dio),
            ),
            activityRegistrationNowProvider.overrideWithValue(() => now),
          ],
        );
        addTearDown(container.dispose);
        await container.read(authProvider.future);
        await container.read(currentUserProvider.future);
        final draft = automatic
            ? ActivityRegistrationDraft(
                activityId: '123',
                currentUserId: 'audit',
                role: role,
                enrollWay: way,
                updatedAt: now,
                teamId: way == 2 ? 10 : null,
                ruleFingerprint: registrationRuleFingerprint(snapshot.activity),
              )
            : null;
        if (draft != null) {
          container
              .read(activityRegistrationDraftStoreProvider.notifier)
              .save(draft);
        }
        var confirmations = 0;
        final result = await container
            .read(activityRegistrationRunnerProvider)
            .run(
              activityId: '123',
              user: user,
              loadSnapshot: () async => snapshot,
              automaticDraft: draft,
              checkContext: () {},
              selectChoice: (choices) async => choices.single,
              selectTeam: (teams, _) async => teams.single,
              confirm: (_, _, _) async {
                confirmations++;
                return true;
              },
            );
        if (scenario == 'team-zero' || scenario == 'participant-no-sex') {
          expect(submitted, isNull);
          expect(result?.result, isA<Failure<String>>());
        } else {
          expect(result?.result, isA<Success<String>>());
          expect(
            submitted?['maleNumber'],
            role == 3
                ? 0
                : way == 2
                ? 2
                : user.sex == 1
                ? 1
                : 0,
          );
          expect(
            submitted?['femaleNumber'],
            role == 3
                ? 0
                : way == 2
                ? 1
                : user.sex == 2
                ? 1
                : 0,
          );
          expect(submitted?['viewNumber'], role == 3 ? 1 : 0);
          expect(
            submitted?['attendNumber'],
            role == 3
                ? 0
                : way == 2
                ? 3
                : 1,
          );
          expect(submitted?['countNumber'], way == 2 ? 3 : 1);
        }
        if (automatic) {
          expect(
            confirmations,
            0,
            reason:
                'valid automatic configuration must not require confirmation',
          );
        }
      });
    }
  }
  for (final platform in [
    TargetPlatform.android,
    TargetPlatform.iOS,
    TargetPlatform.windows,
  ]) {
    for (final scale in [1.0, 2.0]) {
      for (final dark in [false, true]) {
        testWidgets(
          'cancel impacts remain readable $platform scale=$scale dark=$dark',
          (tester) async {
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = const Size(390, 900);
            addTearDown(tester.view.resetDevicePixelRatio);
            addTearDown(tester.view.resetPhysicalSize);
            final now = DateTime(2026, 10, 22, 10);
            final snapshot = ActivityDetailSnapshot(
              activity: Activity(
                id: '123',
                title: 'audit',
                location: '',
                category: '',
                plate: 1,
                status: 4,
                statusName: '待开始',
                startsAt: now.add(const Duration(days: 1)),
                enrollBeginAt: now.subtract(const Duration(hours: 1)),
                enrollEndAt: now.add(const Duration(hours: 1)),
                cancellationEnabled: 1,
                cancellationReviewRequired: 1,
                cancellationTimeLimitHours: 2,
                totalNumber: 20,
                applicantsNumber: 1,
              ),
              enrollment: const EnrollmentInfo(status: 2, statusName: '报名通过'),
            );
            await tester.pumpWidget(
              ProviderScope(
                overrides: [
                  authProvider.overrideWithBuild(
                    (_, _) async => const AuthSession(
                      openId: 'audit',
                      littleOpenId: '',
                      jwtToken: 'stub',
                    ),
                  ),
                  currentUserProvider.overrideWith(AuditCurrentUser.new),
                  activityRegistrationNowProvider.overrideWithValue(() => now),
                  activityDetailSnapshotProvider.overrideWith(
                    (ref, id) async => snapshot,
                  ),
                  cancellationCheckProvider.overrideWith(
                    (ref, id) async => const CancellationCheck(
                      canCancel: true,
                      messageList: [
                        {'name': '队员甲', 'message': '取消后将限制报名七天'},
                        {'name': '', 'message': '取消会影响后续报名，请在确认前仔细阅读本项说明。'},
                        {},
                        null,
                      ],
                    ),
                  ),
                ],
                child: MaterialApp(
                  theme: (dark ? AppTheme.dark : AppTheme.light).copyWith(
                    platform: platform,
                  ),
                  builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(context)
                        .copyWith(textScaler: TextScaler.linear(scale)),
                    child: child!,
                  ),
                  home: const ActivityDetailPage(id: '123'),
                ),
              ),
            );
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 500));
            await tester.tap(find.text('取消报名'));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 500));
            expect(find.text('确认取消'), findsOneWidget);
            expect(find.text('取消原因（必填）'), findsOneWidget);
            await tester.ensureVisible(find.text('确认取消'));
            await tester.pump();
            await tester.tap(find.text('确认取消'));
            await tester.pump();
            expect(find.text('请填写取消原因'), findsOneWidget);
            expect(find.text('队员甲：取消后将限制报名七天'), findsOneWidget);
            expect(find.textContaining('你：取消会影响后续报名'), findsOneWidget);
            for (final width in [
              for (var w = 320; w <= 1600; w += 40) w.toDouble(),
              for (var w = 1600; w >= 320; w -= 40) w.toDouble(),
            ]) {
              tester.view.physicalSize = Size(width, 900);
              await tester.pump(const Duration(milliseconds: 20));
              expect(tester.takeException(), isNull, reason: 'width=$width');
            }
            await tester.ensureVisible(find.text('返回'));
            await tester.tap(find.text('返回'));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 500));
            expect(find.text('确认取消'), findsNothing);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }

  testWidgets(
    'hidden contact phone is excluded while public contact remains clickable',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1280, 1200);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWithBuild((_, _) async => null),
            currentUserProvider.overrideWith(AuditCurrentUser.new),
            activityDetailSnapshotProvider.overrideWith(
              (ref, id) async => ActivityDetailSnapshot(
                activity: Activity(
                  id: id,
                  title: '联系人检查',
                  category: '',
                  location: '',
                  organizers: [
                    ActivityContact.fromJson({
                      'name': '隐藏联系人',
                      'phoneNumber': '13800000000',
                      'hided': 1,
                    }),
                    ActivityContact.fromJson({
                      'name': '公开联系人',
                      'phoneNumber': '13900000000',
                      'hided': 0,
                    }),
                  ],
                ),
                enrollment: const EnrollmentInfo(),
              ),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const ActivityDetailPage(id: '123'),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.textContaining('13800000000'), findsNothing);
      expect(find.textContaining('13900000000'), findsOneWidget);
      expect(find.text('隐藏联系人'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
