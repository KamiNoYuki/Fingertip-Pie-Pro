/// 活动时间短格式（08 `formatDateTime`：「M月d日 HH:mm」）。
///
/// 待签退页与我的活动页共用；之前是待签退页的本地函数。
String formatActivityDateTime(DateTime dt) {
  final value = dt.toLocal();
  final hh = value.hour.toString().padLeft(2, '0');
  final mm = value.minute.toString().padLeft(2, '0');
  return '${value.month}月${value.day}日 $hh:$mm';
}
