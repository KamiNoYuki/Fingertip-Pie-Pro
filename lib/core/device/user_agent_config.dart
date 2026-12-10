class UserAgentConfig {
  const UserAgentConfig({
    this.chrome = const String.fromEnvironment(
      'USER_AGENT_CHROME',
      defaultValue: 'UNAVAILABLE',
    ),
    this.xweb = const String.fromEnvironment(
      'USER_AGENT_XWEB',
      defaultValue: 'UNAVAILABLE',
    ),
    this.mmwebsdkDate = const String.fromEnvironment(
      'USER_AGENT_MMWEBSDK_DATE',
      defaultValue: 'UNAVAILABLE',
    ),
    this.mmwebId = const String.fromEnvironment(
      'USER_AGENT_MMWEBID',
      defaultValue: 'UNAVAILABLE',
    ),
    this.revision = const String.fromEnvironment(
      'USER_AGENT_REV',
      defaultValue: 'UNAVAILABLE',
    ),
    this.windowsWechatHex = const String.fromEnvironment(
      'USER_AGENT_WINDOWS_WECHAT_HEX',
      defaultValue: 'UNAVAILABLE',
    ),
    this.unifiedPcHex = const String.fromEnvironment(
      'USER_AGENT_UNIFIED_PC_HEX',
      defaultValue: 'UNAVAILABLE',
    ),
  });

  // These protocol values cannot be derived reliably from Flutter device APIs.
  // Supply verified values with --dart-define; defaults stay explicitly unknown.
  final String chrome;
  final String xweb;
  final String mmwebsdkDate;
  final String mmwebId;
  final String revision;
  final String windowsWechatHex;
  final String unifiedPcHex;
}
