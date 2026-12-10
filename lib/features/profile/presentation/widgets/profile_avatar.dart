// 我的页头像：有网络头像时显示网络图，否则用 08 原生圆形 + 姓名首字
//（08 `widgets/profile_avatar.dart`：纯原生实现，不用任何图片；
//2026-11-18 整改：旧的 profile_avatar.png 实为整张“我的”页截图，已删）。

import 'package:flutter/material.dart';

import '../../../../app/theme/proto_tokens.dart';
import '../../../../core/image/app_network_image.dart';
import '../../data/models/user_model.dart';

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, required this.user, required this.size});

  final UserModel user;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    final avatar = user.avatar?.trim() ?? '';
    if (avatar.isNotEmpty) {
      final cacheSize = (size * MediaQuery.devicePixelRatioOf(context))
          .round();
      return SizedBox.square(
        dimension: size,
        child: ClipOval(
          child: AppNetworkImage(
            imageUrl: avatar,
            fit: BoxFit.cover,
            memCacheWidth: cacheSize,
            memCacheHeight: cacheSize,
            maxWidthDiskCache: cacheSize,
            maxHeightDiskCache: cacheSize,
            fallbackIcon: Icons.person_rounded,
          ),
        ),
      );
    }
    final first = user.name?.trim().isNotEmpty == true
        ? user.name!.trim().characters.first
        : '校';
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: tokens.profileAvatarBg,
        shape: BoxShape.circle,
      ),
      child: Text(
        first,
        style: TextStyle(
          fontFamily: ProtoTokens.fontFamily,
          fontSize: size * 0.42,
          fontWeight: FontWeight.w600,
          color: tokens.gold,
          height: 1.0,
        ),
      ),
    );
  }
}
