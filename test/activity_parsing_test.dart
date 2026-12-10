// 最小样例（已落到 test/，见 docs/testing/test-system.md）：
// 活动数据解析边界 —— Activity.fromJson
// 依据：lib/features/activity/data/models/activity.dart + activity.g.dart
// 注意：当前 fromJson 对 enrollBeginAt/enrollEndAt 只接受 ISO 字符串或 null，
// 数字时间戳会抛 FormatException；本测试把这一行为钉死，改解析规则时必须同步改测试。
import 'package:fingertip_pie/features/activity/data/models/activity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Map<String, Object?> baseJson() => {
    'id': 'a1',
    'title': '测试活动',
    'location': '校园',
    'startsAt': '2026-09-25T14:00:00',
    'enrollBeginAt': '2026-09-25T10:00:00',
    'enrollEndAt': '2026-09-25T12:00:00',
    'status': 4,
    'totalNumber': 100,
    'applicantsNumber': 30,
  };

  test('解析完整 JSON：时间与名额字段正确', () {
    final activity = Activity.fromJson(baseJson());
    expect(activity.id, 'a1');
    expect(activity.enrollBeginAt, DateTime(2026, 9, 25, 10));
    expect(activity.enrollEndAt, DateTime(2026, 9, 25, 12));
    expect(activity.totalNumber, 100);
    expect(activity.applicantsNumber, 30);
  });

  test('报名时间缺失时解析为 null，不抛错', () {
    final json = baseJson()
      ..remove('enrollBeginAt')
      ..remove('enrollEndAt');
    final activity = Activity.fromJson(json);
    expect(activity.enrollBeginAt, isNull);
    expect(activity.enrollEndAt, isNull);
  });

  test('数字时间戳当前会抛错（行为锁定，改规则前先改测试）', () {
    final json = baseJson()..['enrollBeginAt'] = 1790313600000;
    expect(() => Activity.fromJson(json), throwsA(isA<TypeError>()));
  });
}
