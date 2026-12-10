import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/foundation/foundation.dart';
import '../../domain/activity_business_state.dart';

enum ActivityStatusBadgeType {
  registrationStartingSoon,
  registering,
  registered,
  full,
  ongoing,
  finished,
  reviewing,
  neutral,
}

class ActivityStatusBadge extends StatelessWidget {
  const ActivityStatusBadge({super.key, required this.type, this.label});

  factory ActivityStatusBadge.fromState(
    ActivityBusinessState state, {
    Key? key,
  }) => ActivityStatusBadge(
    key: key,
    type: typeFor(state),
    label: state.presentation?.label ?? '状态待确认',
  );

  factory ActivityStatusBadge.display(String label, ActivityDisplayTone tone) =>
      ActivityStatusBadge(type: _typeForTone(tone), label: label);

  final ActivityStatusBadgeType type;
  final String? label;

  static ActivityStatusBadgeType _typeForTone(ActivityDisplayTone tone) =>
      switch (tone) {
        ActivityDisplayTone.neutral => ActivityStatusBadgeType.neutral,
        ActivityDisplayTone.upcoming =>
          ActivityStatusBadgeType.registrationStartingSoon,
        ActivityDisplayTone.registering => ActivityStatusBadgeType.registering,
        ActivityDisplayTone.registered => ActivityStatusBadgeType.registered,
        ActivityDisplayTone.full => ActivityStatusBadgeType.full,
        ActivityDisplayTone.ongoing => ActivityStatusBadgeType.ongoing,
        ActivityDisplayTone.finished => ActivityStatusBadgeType.finished,
        ActivityDisplayTone.reviewing => ActivityStatusBadgeType.reviewing,
      };

  static ActivityStatusBadgeType typeFor(ActivityBusinessState state) {
    return _typeForTone(
      state.presentation?.tone ?? ActivityDisplayTone.neutral,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foreground = switch (type) {
      ActivityStatusBadgeType.registrationStartingSoon =>
        colors.registrationStartingSoon,
      ActivityStatusBadgeType.registering => colors.activityRegistering,
      ActivityStatusBadgeType.registered => colors.registered,
      ActivityStatusBadgeType.full => colors.fullCapacity,
      ActivityStatusBadgeType.ongoing => colors.ongoing,
      ActivityStatusBadgeType.finished => colors.finished,
      ActivityStatusBadgeType.reviewing => colors.reviewing,
      ActivityStatusBadgeType.neutral => colors.textSecondary,
    };
    final resolvedLabel =
        label ??
        switch (type) {
          ActivityStatusBadgeType.registrationStartingSoon => '即将开始报名',
          ActivityStatusBadgeType.registering => '报名中',
          ActivityStatusBadgeType.registered => '已报名',
          ActivityStatusBadgeType.full => '名额已满',
          ActivityStatusBadgeType.ongoing => '进行中',
          ActivityStatusBadgeType.finished => '已结束',
          ActivityStatusBadgeType.reviewing => '完结审核中',
          ActivityStatusBadgeType.neutral => '状态待确认',
        };
    return AppBadge(
      label: resolvedLabel,
      variant: AppBadgeVariant.status,
      foregroundColor: foreground,
      backgroundColor: Color.alphaBlend(
        foreground.withValues(alpha: .12),
        colors.surfaceRaised,
      ),
    );
  }
}
