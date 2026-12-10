import 'package:flutter/material.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/app_logger.dart';
import '../../data/settings_repository.dart';

part 'settings_provider.g.dart';

@Riverpod(keepAlive: true)
SettingsRepository settingsRepository(Ref ref) => SettingsRepository();

@Riverpod(keepAlive: true)
class Settings extends _$Settings {
  @override
  Future<ThemeMode> build() async {
    try {
      return await ref.watch(settingsRepositoryProvider).getThemeMode();
    } catch (_) {
      appLogger.w('settings.restore.failure');
      return ThemeMode.system;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    await ref.read(settingsRepositoryProvider).setThemeMode(mode);
    if (ref.mounted) state = AsyncData(mode);
  }
}

final wechatVersionProvider = FutureProvider<String>(
  (ref) => ref.watch(settingsRepositoryProvider).getWechatVersion(),
);
