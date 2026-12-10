import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../privacy/data/privacy_repository.dart';
import '../../domain/activity_sign_in.dart';
import 'direct_sign_in_runner.dart';

class AndroidLocationStatus {
  const AndroidLocationStatus({
    required this.fine,
    required this.coarse,
    required this.enabled,
  });
  final bool fine;
  final bool coarse;
  final bool enabled;
  factory AndroidLocationStatus.fromMap(Map<Object?, Object?> map) =>
      AndroidLocationStatus(
        fine: map['fine'] == true,
        coarse: map['coarse'] == true,
        enabled: map['locationEnabled'] == true,
      );
}

class AndroidLocationService
    implements SignInLocationSource, CancelableSignInLocationSource {
  AndroidLocationService(this._ref, {MethodChannel? channel})
    : _channel =
          channel ?? const MethodChannel('com.sho.fingertip.pie.pro/location');
  final Ref _ref;
  final MethodChannel _channel;
  bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  bool get _consented {
    final choices = _ref.read(privacyChoicesProvider).asData?.value;
    return choices?.policy == true && choices?.location == true;
  }

  Future<AndroidLocationStatus> status() async => AndroidLocationStatus.fromMap(
    await _channel.invokeMapMethod<Object?, Object?>('status') ?? const {},
  );
  Future<AndroidLocationStatus> requestPermission() async {
    if (!_consented) throw const ApiException('请先同意位置使用说明。');
    return AndroidLocationStatus.fromMap(
      await _channel.invokeMapMethod<Object?, Object?>('requestPermission') ??
          const {},
    );
  }

  Future<bool> openAppSettings() async =>
      await _channel.invokeMethod<bool>('openAppSettings') ?? false;
  Future<bool> openLocationSettings() async =>
      await _channel.invokeMethod<bool>('openLocationSettings') ?? false;

  @override
  Future<SignInLocation> current() async {
    if (!supported) throw const ApiException('当前设备尚未配置定位服务。');
    if (!_consented) throw const ApiException('请先同意位置使用说明。');
    try {
      final point = await _channel.invokeMapMethod<Object?, Object?>('locate', {
        'consent': true,
      });
      if (!_consented) throw const ApiException('位置使用授权已撤回。');
      final latitude = point?['latitude'];
      final longitude = point?['longitude'];
      if (latitude is! num || longitude is! num) {
        throw const ApiException('无法确认当前位置。');
      }
      return SignInLocation.gcj02(latitude.toDouble(), longitude.toDouble());
    } on PlatformException catch (error) {
      throw ApiException(error.message ?? '定位服务暂不可用。');
    } on MissingPluginException {
      throw const ApiException('当前设备尚未配置定位服务。');
    }
  }

  @override
  Future<void> cancel() async {
    if (!supported) return;
    try {
      await _channel.invokeMethod<void>('cancel');
    } on PlatformException {
      /* Already stopped. */
    } on MissingPluginException {
      /* Unsupported platform. */
    }
  }

  Future<void> withdraw() async {
    if (!supported) return;
    try {
      await _channel.invokeMethod<void>('withdraw');
    } on PlatformException {
      throw const ApiException('应用已停止定位，但无法更新定位服务授权状态。');
    } on MissingPluginException {
      // Unsupported platform.
    }
  }
}

final androidLocationServiceProvider = Provider<AndroidLocationService>(
  (ref) => AndroidLocationService(ref),
);
