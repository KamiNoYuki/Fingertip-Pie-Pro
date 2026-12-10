import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../privacy/data/privacy_repository.dart';
import '../../../privacy/presentation/privacy_pages.dart';
import '../providers/android_location_service.dart';

enum SignLocationUse { signIn, signOut }

Future<bool> ensureSignLocationPermission({
  required BuildContext context,
  required WidgetRef ref,
  required AndroidLocationService service,
  required bool Function() isActive,
  SignLocationUse use = SignLocationUse.signIn,
}) async {
  final action = use == SignLocationUse.signIn ? '签到' : '签退';
  if (!service.supported) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('当前设备尚不支持定位$action。')));
    return false;
  }
  if (ref.read(privacyChoicesProvider).asData?.value.location != true) {
    final agreed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(use == SignLocationUse.signIn ? '使用位置完成签到' : '使用位置检查签退'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${use == SignLocationUse.signIn ? '签到' : '检查签退位置'}时需要获取设备当前位置，并将经纬度提交给活动服务。定位由高德开放平台定位 SDK 提供，SDK 可能处理设备及网络信息。暂不使用时，定位$action不可用。',
              ),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const PrivacyPolicyPage(),
                  ),
                ),
                child: const Text('查看隐私政策及高德 SDK 说明'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('暂不使用'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('同意并继续'),
          ),
        ],
      ),
    );
    if (agreed != true || !isActive()) return false;
    await ref.read(privacyChoicesProvider.notifier).acceptLocation();
  }
  if (!isActive()) return false;
  var status = await service.status();
  if (!isActive() ||
      ref.read(privacyChoicesProvider).asData?.value.location != true) {
    return false;
  }
  if (!status.fine) status = await service.requestPermission();
  // 系统权限弹窗本身会让应用短暂切后台（paused），权限结果先于
  // onResume 回到 Dart，因此刚拿到拒绝结果时 isActive() 里的前台
  // 态仍为 false。若先判 isActive() 就直接 return，会跳过下面
  // 「无法获取精确位置」弹窗，用户只看到页面回到初始态（真机 P04
  // 复现：两次拒绝均无说明、无设置入口）。用户刚在系统弹窗里点
  // 了拒绝，人还在当前流程里，所以拒绝分支不经过 isActive() 这一
  // 关，只以 context.mounted 兜底；真正离开页面/会话变化，仍由
  // 返回 true 之前那一关与外层 _search 的 active() 守住。
  // 但光 mounted 不够：页面仍挂载、却已被其他路由盖住时，弹窗会
  // 出现在用户已离开的页面上（审查十四低发现）。系统权限弹窗是
  // 模态的，用户点拒绝时当前路由仍是顶层路由，所以再加一道
  // ModalRoute.isCurrentOf 守住「当前路由」这一边界；无路由祖先
  // 时按 true 处理（与调用方 active() 的 fallback 一致），不影响
  // P04 修复（系统弹窗刚关时路由仍是当前路由）。
  if (!status.fine || !status.enabled) {
    if (!context.mounted || !(ModalRoute.isCurrentOf(context) ?? true)) {
      return false;
    }
    final proceed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('无法获取精确位置'),
        content: Text(
          !status.fine
              ? '尚未开启精确位置，暂无法使用定位$action。'
              : '系统定位服务未开启，暂无法使用定位$action。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('打开设置'),
          ),
        ],
      ),
    );
    if (proceed == true) {
      if (!status.fine) {
        await service.openAppSettings();
      } else {
        await service.openLocationSettings();
      }
    }
    return false;
  }
  if (!isActive()) return false;
  return true;
}
