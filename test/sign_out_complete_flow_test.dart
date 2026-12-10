import 'dart:convert';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/features/activity/data/models/sign_out_evaluation_rule.dart';
import 'package:fingertip_pie/features/activity/data/repositories/activity_repository.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/sign_out_evaluation_page.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_sign_out_provider.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/shared/widgets/foundation/proto_detail_button.dart';

import 'support/stub_adapter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const session = AuthSession(
    openId: 'open',
    littleOpenId: '',
    jwtToken: 'jwt',
  );
  testWidgets(
    'location sign-out prepares observed fields and submits answers once',
    (tester) async {
      final client = Dio(BaseOptions(baseUrl: 'https://example.test'));
      addTearDown(client.close);
      final paths = <String>[];
      Map? submitted;
      client.httpClientAdapter = StubAdapter((request) {
        paths.add(request.path);
        if (request.path == ApiEndpoints.signActivityPartial) {
          return jsonResponse({
            'code': 0,
            'data': {
              'checkOutType': 0,
              'signOuted': 0,
              'participantRole': 3,
              'ruleList': [
                {'role': 3, 'enrolled': 0, 'signOut': 0},
              ],
            },
          });
        }
        if (request.path == ApiEndpoints.evaluateRules) {
          expect(request.queryParameters, {
            'activityId': 1,
            'signId': 2,
            'latitude': '',
            'longitude': '',
            'isEnrolled': 0,
            'fileUrl': '',
            'fileName': '',
            'type': 1,
            'isSignOuted': 0,
            'checkOutType': 0,
          });
          return jsonResponse({
            'code': 0,
            'data': [
              {
                'id': 64,
                'itemName': '现场秩序',
                'plate': 2,
                'schoolId': 6,
                'type': 1,
              },
              {
                'id': 70,
                'itemName': '评价留言',
                'plate': 2,
                'schoolId': 6,
                'type': 2,
              },
            ],
          });
        }
        expect(request.path, ApiEndpoints.signOutSave);
        submitted = request.data is String
            ? jsonDecode(request.data as String) as Map
            : request.data as Map;
        return jsonResponse({'code': 0, 'message': '成功', 'data': '成功'});
      });
      final query = SignOutEvaluationRuleQuery.checked(
        activityId: 1,
        signId: 2,
        initialType: 1,
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            activityRepositoryProvider.overrideWithValue(
              ActivityRepository(client),
            ),
            authProvider.overrideWithBuild((_, _) async => session),
          ],
          child: MaterialApp(
            home: SignOutEvaluationPage(
              query: query,
              originatingSession: session,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('提交评价并签退'));
      await tester.pump();
      expect(find.text('请为每个评分项目选择星级。'), findsOneWidget);
      await tester.tap(find.byTooltip('现场秩序 4 星'));
      await tester.tap(find.text('提交评价并签退'));
      await tester.pump();
      expect(find.text('请填写每项评价留言。'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '很好');
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      for (var width = 1280.0; width >= 320; width -= 40) {
        tester.view.physicalSize = Size(width, 700);
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'width $width');
      }
      await tester.ensureVisible(find.text('提交评价并签退'));
      await tester.tap(find.text('提交评价并签退'));
      await tester.pumpAndSettle();
      expect(find.text('签退成功。'), findsOneWidget);
      expect(
        paths.where((path) => path == ApiEndpoints.signOutSave).length,
        1,
      );
      expect(submitted!['activityId'], '1');
      expect(submitted!['signId'], '2');
      expect(submitted!['itemList'], [
        {
          'id': 64,
          'itemName': '现场秩序',
          'plate': 2,
          'schoolId': 6,
          'type': 1,
          'itemId': 64,
          'star': 4,
        },
        {
          'id': 70,
          'itemName': '评价留言',
          'plate': 2,
          'schoolId': 6,
          'type': 2,
          'itemId': 70,
          'content': '很好',
        },
      ]);
      expect(
        tester
            .widget<ProtoDetailButton>(find.byType(ProtoDetailButton))
            .onPressed,
        isNull,
      );
    },
  );

  testWidgets(
    'required work uploads before signing out with no evaluation items',
    (tester) async {
      final client = Dio(BaseOptions(baseUrl: 'https://example.test'));
      addTearDown(client.close);
      final paths = <String>[];
      var uploadSucceeds = false;
      client.httpClientAdapter = StubAdapter((request) {
        paths.add(request.path);
        switch (paths.last) {
          case ApiEndpoints.signActivityPartial:
            return jsonResponse({
              'code': 0,
              'data': {
                'checkOutType': 2,
                'signOuted': 1,
                'participantRole': 3,
                'isCaptain': 1,
                'ruleList': [
                  {'role': 3, 'signOut': 1},
                ],
              },
            });
          case ApiEndpoints.evaluateRules:
            expect(request.queryParameters['isEnrolled'], 1);
            expect(request.queryParameters['type'], 2);
            return jsonResponse({'code': 0, 'data': []});
          case ApiEndpoints.fileUpload:
            final form = request.data as FormData;
            expect(Map.fromEntries(form.fields), {'type': '2'});
            expect(form.files.single.key, 'file');
            expect(form.files.single.value.filename, 'work.pdf');
            return uploadSucceeds
                ? jsonResponse({
                    'code': 0,
                    'data': 'https://example.test/work.pdf',
                  })
                : jsonResponse({'code': 101, 'message': '上传失败'});
          case ApiEndpoints.signOutSave:
            final body = request.data is String
                ? jsonDecode(request.data as String) as Map
                : request.data as Map;
            expect(body['fileName'], 'work.pdf');
            expect(body['fileUrl'], 'https://example.test/work.pdf');
            expect(body['itemList'], isEmpty);
            return jsonResponse({'code': 0});
          default:
            fail('Unexpected request: ${request.path}');
        }
      });
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            activityRepositoryProvider.overrideWithValue(
              ActivityRepository(client),
            ),
            authProvider.overrideWithBuild((_, _) async => session),
            signOutWorkPickerProvider.overrideWithValue(
              (_) async => XFile.fromData(
                Uint8List.fromList([37, 80, 68, 70]),
                path: 'work.pdf',
                name: 'work.pdf',
              ),
            ),
          ],
          child: MaterialApp(
            home: SignOutEvaluationPage(
              query: SignOutEvaluationRuleQuery.checked(
                activityId: 1,
                signId: 2,
              ),
              originatingSession: session,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final submit = find.text('提交评价并签退');
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.text('请选择需要提交的签退作品。'), findsOneWidget);
      expect(paths, [
        ApiEndpoints.signActivityPartial,
        ApiEndpoints.evaluateRules,
      ]);
      await tester.tap(find.text('选择文件'));
      await tester.pumpAndSettle();
      expect(find.text('work.pdf'), findsOneWidget);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.text('上传失败'), findsOneWidget);
      expect(paths.where((path) => path == ApiEndpoints.signOutSave), isEmpty);
      uploadSucceeds = true;
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.text('签退成功。'), findsOneWidget);
      expect(paths, [
        ApiEndpoints.signActivityPartial,
        ApiEndpoints.evaluateRules,
        ApiEndpoints.fileUpload,
        ApiEndpoints.fileUpload,
        ApiEndpoints.signOutSave,
      ]);
    },
  );

  test('original source resolves scene, entry type and captain work', () {
    SignOutActivityFields fields(bool scene, int mode, int captain) =>
        SignOutActivityFields.fromJson({
          'checkOutType': mode,
          'signOuted': scene ? 1 : 0,
          'participantRole': 3,
          'isCaptain': captain,
          'ruleList': [
            {'role': 3, 'enrolled': 0, 'signOut': 1},
          ],
        });
    final direct = SignOutEvaluationRuleQuery.checked(
      activityId: 1,
      signId: 2,
      initialType: 1,
    );
    final standard = SignOutEvaluationRuleQuery.checked(
      activityId: 1,
      signId: 2,
    );
    expect(fields(false, 0, 0).prepareSubmission(standard)!.type, 1);
    expect(fields(true, 1, 1).prepareSubmission(direct)!.type, 1);
    expect(fields(true, 1, 1).prepareSubmission(standard)!.type, 2);
    final result = fields(true, 2, 1).prepareSubmission(direct)!;
    expect(result.type, 2);
    expect(result.isEnrolled, 1);
    expect(result.latitude, '');
    expect(fields(true, 2, 0).prepareSubmission(direct)!.isEnrolled, 0);
    expect(
      fields(false, 0, 1).prepareSubmission(
        SignOutEvaluationRuleQuery.preview(activityId: 1, signId: 2),
      ),
      isNull,
    );
    expect(
      () => fields(false, 5, 0).prepareSubmission(direct),
      throwsFormatException,
    );
  });
}
