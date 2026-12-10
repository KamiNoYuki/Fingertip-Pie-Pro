import '../../domain/activity_sign_in.dart';

/// Presents each result without equating an unknown outcome with success.
String signInFeedbackMessage(SignInResult result) {
  final message = result.message?.trim();
  if (message != null && message.isNotEmpty) return message;
  return switch (result.kind) {
    SignInResultKind.succeeded => '签到成功。',
    SignInResultKind.locationRejected => '定位校验未通过，请联系活动负责人。',
    SignInResultKind.rejected => '签到未成功，请稍后重试。',
    SignInResultKind.uncertain => '签到结果待确认，请查看活动记录。',
    SignInResultKind.inFlight => '签到正在处理中，请稍候。',
    SignInResultKind.recordObserved => '查询到签到记录，本次结果仍需核实。',
    SignInResultKind.blocked => '当前无法签到，请检查活动状态后重试。',
  };
}
