import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../core/services/external_link_service.dart';

class AutoLinkSegment {
  const AutoLinkSegment({required this.text, this.type, this.target});

  final String text;
  final ExternalLinkType? type;
  final String? target;

  bool get isLink => type != null && target != null;
}

class AutoLinkParser {
  const AutoLinkParser();

  static final _url = RegExp(
    r'''(?:https?://|www\.)[A-Z0-9\-._~:/?#\[\]@!$&'()*+,;=%]+''',
    caseSensitive: false,
  );
  static final _email = RegExp(
    r'[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}',
    caseSensitive: false,
  );
  static final _qqGroupWithContext = RegExp(
    r'(?:QQ\s*群(?:号|交流群)?|群号|加群|进群|入群|群聊|交流群|活动群|通知群)'
    r'([^\d\r\n]{0,12})(\d{5,12})(?!\d)',
    caseSensitive: false,
  );
  static final _qqRoleField = RegExp(
    r'(已报名同学|报名同学|参与者|参加者|观摩者|组织者)\s*'
    r'(QQ\s*群|交流群|活动群|通知群|群聊|群)?\s*'
    r'[:：]\s*(\d{5,12})(?!\d)',
    caseSensitive: false,
  );
  static final _qqSectionContext = RegExp(
    r'QQ\s*群(?:号|信息|交流群)?|群号|加群|进群|入群|'
    r'群聊(?:信息)?|交流群|活动群|通知群|群信息|联系方式',
    caseSensitive: false,
  );
  static final _qqContextBlocker = RegExp(r'人数|编号|时间|日期|积分|电话|手机|号码段');
  static final _labeledPhone = RegExp(
    r'(?:联系电话|咨询电话|电话号码|手机号|手机|电话)\s*[:：]?\s*'
    r'((?:\+?86[-\s]?)?1[3-9]\d{9}|0\d{2,3}-?\d{7,8}|(?<!\d)\d{5,12}(?!\d))',
  );
  static final _mobilePhone = RegExp(r'(?<!\d)1[3-9]\d{9}(?!\d)');
  static final _landline = RegExp(r'(?<!\d)0\d{2,3}-\d{7,8}(?!\d)');
  static final _urlTrailingPunctuation = RegExp(r'[，。；：！？、）】》”’.,;:!?]+$');

  List<AutoLinkSegment> parse(String text) {
    if (text.isEmpty) return const [AutoLinkSegment(text: '')];
    final candidates = <_Candidate>[];
    for (final match in _url.allMatches(text)) {
      final raw = match.group(0)!;
      final target = raw.replaceFirst(_urlTrailingPunctuation, '');
      if (target.isNotEmpty) {
        candidates.add(
          _Candidate(
            match.start,
            match.start + target.length,
            ExternalLinkType.url,
            target,
            2,
          ),
        );
      }
    }
    _addMatches(candidates, text, _email, ExternalLinkType.email, 0, 1);
    _addMatches(candidates, text, _labeledPhone, ExternalLinkType.phone, 1, 0);
    _addMatches(candidates, text, _mobilePhone, ExternalLinkType.phone, 0, 0);
    _addMatches(candidates, text, _landline, ExternalLinkType.phone, 0, 0);
    _addQqGroupMatches(candidates, text);
    candidates.sort((a, b) {
      final priority = a.priority.compareTo(b.priority);
      return priority != 0 ? priority : a.start.compareTo(b.start);
    });

    final accepted = <_Candidate>[];
    for (final candidate in candidates) {
      if (accepted.any((item) => candidate.overlaps(item))) continue;
      accepted.add(candidate);
    }
    accepted.sort((a, b) => a.start.compareTo(b.start));

    final segments = <AutoLinkSegment>[];
    var cursor = 0;
    for (final candidate in accepted) {
      if (candidate.start > cursor) {
        segments.add(
          AutoLinkSegment(text: text.substring(cursor, candidate.start)),
        );
      }
      segments.add(
        AutoLinkSegment(
          text: text.substring(candidate.start, candidate.end),
          type: candidate.type,
          target: candidate.target,
        ),
      );
      cursor = candidate.end;
    }
    if (cursor < text.length) {
      segments.add(AutoLinkSegment(text: text.substring(cursor)));
    }
    return segments;
  }

  static void _addMatches(
    List<_Candidate> candidates,
    String text,
    RegExp expression,
    ExternalLinkType type,
    int group,
    int priority,
  ) {
    for (final match in expression.allMatches(text)) {
      final target = match.group(group);
      if (target == null || target.isEmpty) continue;
      final groupOffset = match.group(0)!.indexOf(target);
      final start = match.start + groupOffset;
      candidates.add(
        _Candidate(start, start + target.length, type, target, priority),
      );
    }
  }

  static void _addQqGroupMatches(List<_Candidate> candidates, String text) {
    for (final match in _qqGroupWithContext.allMatches(text)) {
      final bridge = match.group(1)!;
      if (_qqContextBlocker.hasMatch(bridge)) continue;
      _addMatchGroup(candidates, match, 2, ExternalLinkType.qqGroup, 3);
    }

    for (final match in _qqRoleField.allMatches(text)) {
      final explicitGroupLabel = match.group(2)?.isNotEmpty == true;
      if (!explicitGroupLabel &&
          !_hasNearbyQqSectionContext(text, match.start)) {
        continue;
      }
      _addMatchGroup(candidates, match, 3, ExternalLinkType.qqGroup, 3);
    }
  }

  static bool _hasNearbyQqSectionContext(String text, int roleStart) {
    const maximumContextLength = 180;
    final contextStart = roleStart > maximumContextLength
        ? roleStart - maximumContextLength
        : 0;
    final context = text.substring(contextStart, roleStart);
    final matches = _qqSectionContext.allMatches(context).toList();
    if (matches.isEmpty) return false;

    final afterContext = context.substring(matches.last.end);
    final lineBreaks = RegExp(r'\r\n|\r|\n').allMatches(afterContext).length;
    return lineBreaks <= 4 && !_qqContextBlocker.hasMatch(afterContext);
  }

  static void _addMatchGroup(
    List<_Candidate> candidates,
    RegExpMatch match,
    int group,
    ExternalLinkType type,
    int priority,
  ) {
    final target = match.group(group);
    if (target == null || target.isEmpty) return;
    final groupOffset = match.group(0)!.lastIndexOf(target);
    final start = match.start + groupOffset;
    candidates.add(
      _Candidate(start, start + target.length, type, target, priority),
    );
  }
}

class AutoLinkText extends StatefulWidget {
  const AutoLinkText({
    super.key,
    required this.text,
    this.style,
    this.linkStyle,
    this.maxLines,
    this.overflow,
    this.onOpenFailed,
    this.parser = const AutoLinkParser(),
    this.linkService = const ExternalLinkService(),
  });

  final String text;
  final TextStyle? style;
  final TextStyle? linkStyle;
  final int? maxLines;
  final TextOverflow? overflow;
  final ValueChanged<ExternalLinkType>? onOpenFailed;
  final AutoLinkParser parser;
  final ExternalLinkService linkService;

  @override
  State<AutoLinkText> createState() => _AutoLinkTextState();
}

class _AutoLinkTextState extends State<AutoLinkText> {
  late List<AutoLinkSegment> _segments;
  final _recognizers = <TapGestureRecognizer>[];

  @override
  void initState() {
    super.initState();
    _segments = widget.parser.parse(widget.text);
  }

  @override
  void didUpdateWidget(covariant AutoLinkText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text || oldWidget.parser != widget.parser) {
      _disposeRecognizers();
      _segments = widget.parser.parse(widget.text);
    }
  }

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  void _disposeRecognizers() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();
  }

  @override
  Widget build(BuildContext context) {
    _disposeRecognizers();
    final linkStyle =
        widget.linkStyle ??
        TextStyle(
          color: Theme.of(context).colorScheme.primary,
          decoration: TextDecoration.underline,
          decorationColor: Theme.of(context).colorScheme.primary,
        );
    return Text.rich(
      TextSpan(
        style: widget.style,
        children: [
          for (final segment in _segments)
            if (!segment.isLink)
              TextSpan(text: segment.text)
            else
              TextSpan(
                text: segment.text,
                style: linkStyle,
                recognizer: _recognizerFor(segment),
              ),
        ],
      ),
      maxLines: widget.maxLines,
      overflow: widget.overflow ?? TextOverflow.clip,
    );
  }

  TapGestureRecognizer _recognizerFor(AutoLinkSegment segment) {
    final recognizer = TapGestureRecognizer()
      ..onTap = () async {
        final opened = await widget.linkService.open(
          segment.type!,
          segment.target!,
        );
        if (!opened && mounted) widget.onOpenFailed?.call(segment.type!);
      };
    _recognizers.add(recognizer);
    return recognizer;
  }
}

class _Candidate {
  const _Candidate(this.start, this.end, this.type, this.target, this.priority);

  final int start;
  final int end;
  final ExternalLinkType type;
  final String target;
  final int priority;

  bool overlaps(_Candidate other) => start < other.end && end > other.start;
}
