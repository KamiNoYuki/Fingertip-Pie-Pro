import 'activity_sign_qr.dart';

class SiteRegistrationQr {
  SiteRegistrationQr._(this.activityId, this.payload);
  final int activityId;
  final Map<String, dynamic> payload;

  /// Preserve the decoded JSON type used by the original client in POST bodies.
  Object get requestActivityId => payload['activityId'] as Object;

  factory SiteRegistrationQr.decode(String raw) {
    final data = ActivitySignQrDecoder().decodePayload(
      raw,
      entry: ActivityQrEntry.scanner,
    );
    int? integer(Object? value) => switch (value) {
      int n => n,
      String s => int.tryParse(s.trim()),
      _ => null,
    };
    final id = integer(data['activityId']);
    if (integer(data['type']) != 2 || id == null || id <= 0) {
      throw const FormatException('不是有效的现场报名二维码。');
    }
    return SiteRegistrationQr._(id, data);
  }
}
