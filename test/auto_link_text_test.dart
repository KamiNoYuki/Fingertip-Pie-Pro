import 'package:fingertip_pie/core/services/external_link_service.dart';
import 'package:fingertip_pie/shared/widgets/auto_link_text.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const parser = AutoLinkParser();

  test('recognizes phone, QQ group, URL and email without changing text', () {
    const source =
        '联系电话：13800138000\n'
        'QQ群：123456789\n'
        '官网：https://example.com。\n'
        '邮箱：test@example.com';
    final segments = parser.parse(source);

    expect(segments.map((segment) => segment.text).join(), source);
    expect(
      segments
          .where((segment) => segment.isLink)
          .map((segment) => segment.type),
      [
        ExternalLinkType.phone,
        ExternalLinkType.qqGroup,
        ExternalLinkType.url,
        ExternalLinkType.email,
      ],
    );
    expect(
      segments
          .where((segment) => segment.isLink)
          .map((segment) => segment.target),
      ['13800138000', '123456789', 'https://example.com', 'test@example.com'],
    );
  });

  test(
    'does not treat activity IDs, dates, times, counts or scores as links',
    () {
      const source =
          '活动编号：20260925001\n'
          '活动时间：2026-09-25 19:00\n'
          '活动人数：80\n'
          '积分：9';

      expect(parser.parse(source).where((segment) => segment.isLink), isEmpty);
    },
  );

  test('recognizes QQ only with context and trims URL punctuation', () {
    const source = '普通编号 123456789，群号：987654321，访问 www.example.com），谢谢。';
    final links = parser
        .parse(source)
        .where((segment) => segment.isLink)
        .toList(growable: false);

    expect(links.length, 2);
    expect(links[0].type, ExternalLinkType.qqGroup);
    expect(links[0].target, '987654321');
    expect(links[1].type, ExternalLinkType.url);
    expect(links[1].target, 'www.example.com');
  });

  test('recognizes direct QQ group semantics', () {
    const source =
        'QQ群：1234567890\n'
        '请已报名同学加入QQ群9876543210\n'
        '请加入QQ交流群1122334455';

    final links = parser
        .parse(source)
        .where((segment) => segment.type == ExternalLinkType.qqGroup)
        .toList(growable: false);

    expect(links.map((segment) => segment.target), [
      '1234567890',
      '9876543210',
      '1122334455',
    ]);
  });

  test('recognizes role fields with explicit or nearby QQ context', () {
    const source =
        'QQ群：\n\n'
        '参与者：1234567890\n\n'
        '观摩者：9876543210\n'
        '组织者QQ群：5566778899';

    final segments = parser.parse(source);
    final qqGroups = segments
        .where((segment) => segment.type == ExternalLinkType.qqGroup)
        .toList(growable: false);

    expect(segments.map((segment) => segment.text).join(), source);
    expect(qqGroups.map((segment) => segment.target), [
      '1234567890',
      '9876543210',
      '5566778899',
    ]);
  });

  test('recognizes role fields in a contact-information section', () {
    const source =
        '联系方式\n'
        '参加者：1234567890\n'
        '观摩者：9876543210';

    expect(
      parser
          .parse(source)
          .where((segment) => segment.type == ExternalLinkType.qqGroup)
          .map((segment) => segment.target),
      ['1234567890', '9876543210'],
    );
  });

  test('does not infer QQ groups from unrelated numeric semantics', () {
    const source =
        '活动编号：1234567890\n'
        '联系电话：1234567890\n'
        '活动人数：1234567890人\n'
        '积分：1234567890\n'
        '加群人数：1234567890\n'
        '参与者人数：1234567890';

    final links = parser.parse(source).where((segment) => segment.isLink);

    expect(
      links.where((segment) => segment.type == ExternalLinkType.qqGroup),
      isEmpty,
    );
    expect(
      links
          .where((segment) => segment.type == ExternalLinkType.phone)
          .single
          .target,
      '1234567890',
    );
  });

  test('gives mobile phone recognition priority over QQ context', () {
    const source = 'QQ群：13800138000';
    final link = parser.parse(source).where((segment) => segment.isLink).single;

    expect(link.type, ExternalLinkType.phone);
    expect(link.target, '13800138000');
  });

  testWidgets('link taps delegate every supported target to the link service', (
    tester,
  ) async {
    final service = _RecordingLinkService();
    await tester.pumpWidget(
      MaterialApp(
        home: AutoLinkText(
          text:
              '电话：13800138000 QQ群：123456789 '
              'https://example.com test@example.com',
          linkService: service,
        ),
      ),
    );

    final text = tester.widget<Text>(
      find.descendant(
        of: find.byType(AutoLinkText),
        matching: find.byType(Text),
      ),
    );
    final spans = (text.textSpan! as TextSpan).children!.cast<TextSpan>();
    for (final span in spans.where((span) => span.recognizer != null)) {
      (span.recognizer as TapGestureRecognizer).onTap!.call();
    }
    await tester.pump();

    expect(service.opened, [
      (ExternalLinkType.phone, '13800138000'),
      (ExternalLinkType.qqGroup, '123456789'),
      (ExternalLinkType.url, 'https://example.com'),
      (ExternalLinkType.email, 'test@example.com'),
    ]);
  });
}

class _RecordingLinkService extends ExternalLinkService {
  final opened = <(ExternalLinkType, String)>[];

  @override
  Future<bool> open(ExternalLinkType type, String target) async {
    opened.add((type, target));
    return true;
  }
}
