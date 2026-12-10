import 'package:flutter/material.dart';

import '../../../../app/theme/proto_tokens.dart';
import '../../../../shared/widgets/proto_icon.dart';

enum _MetadataAppearance { signRecord, myActivities, plaza }

/// A single-line icon and value in an activity card.
class ActivityMetadataRow extends StatelessWidget {
  const ActivityMetadataRow({
    required this.icon,
    required this.text,
    this.topSpacing = 5,
    super.key,
  }) : _appearance = _MetadataAppearance.signRecord;

  const ActivityMetadataRow.myActivities({
    required this.icon,
    required this.text,
    super.key,
  }) : _appearance = _MetadataAppearance.myActivities,
       topSpacing = 5;

  const ActivityMetadataRow.plaza({
    required this.icon,
    required this.text,
    super.key,
  }) : _appearance = _MetadataAppearance.plaza,
       topSpacing = 0;

  final String icon;
  final String text;
  final double topSpacing;
  final _MetadataAppearance _appearance;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    final (color, iconSize, gap, fontSize, lineHeight) = switch (_appearance) {
      _MetadataAppearance.signRecord => (tokens.pfMuted, 12.0, 5.0, 10.0, 1.5),
      _MetadataAppearance.myActivities => (
        tokens.pfMuted,
        12.0,
        5.0,
        10.0,
        1.35,
      ),
      _MetadataAppearance.plaza => (tokens.plazaMetaText, 15.0, 7.0, 9.0, null),
    };
    final row = Row(
      children: [
        ProtoIcon(icon, size: iconSize, color: color),
        SizedBox(width: gap),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: ProtoTokens.fontFamily,
              fontSize: fontSize,
              height: lineHeight,
              color: color,
            ),
          ),
        ),
      ],
    );
    if (_appearance == _MetadataAppearance.plaza) {
      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 20),
        child: row,
      );
    }
    return Padding(
      padding: EdgeInsets.only(top: topSpacing),
      child: row,
    );
  }
}
