import 'activity.dart';
import 'enrollment_info.dart';

class ActivityDetailSnapshot {
  const ActivityDetailSnapshot({
    required this.activity,
    required this.enrollment,
  });

  final Activity activity;
  final EnrollmentInfo enrollment;
}
