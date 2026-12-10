import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers/core_providers.dart';
import '../../../../core/network/api_exception.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/schedule_models.dart';
import '../../data/repositories/schedule_repository.dart';
import '../../domain/schedule_calendar.dart';

// Shared repository, also used by the existing Auth flow before entering Home.
final scheduleRepositoryProvider = Provider<ScheduleRepository>(
  (ref) => ScheduleRepository(ref.watch(dioClientProvider).dio),
);

final scheduleProvider = AsyncNotifierProvider<ScheduleNotifier, ScheduleData>(
  ScheduleNotifier.new,
  retry: (retryCount, error) => null,
);

class ScheduleNotifier extends AsyncNotifier<ScheduleData> {
  int _generation = 0;
  @override
  Future<ScheduleData> build() async {
    final generation = ++_generation;
    _writing = false;
    final session = ref.watch(authProvider).asData?.value;
    final token = session?.courseToken;
    if (token == null || token.isEmpty) {
      throw const ApiException('请退出后使用 OpenId 和智慧移通登录密码登录，以连接课表。');
    }
    final data = await ref.watch(scheduleRepositoryProvider).load(token);
    if (ref.mounted && generation == _generation) _uncertainWrite = false;
    return data;
  }

  bool _writing = false;
  bool get writing => _writing;
  bool _uncertainWrite = false;
  bool get uncertainWrite => _uncertainWrite;

  Future<void> refresh() async {
    if (_writing || state.isLoading) return;
    ref.invalidateSelf();
    try {
      await future;
    } catch (_) {
      // The provider exposes the load error; do not fail RefreshIndicator.
    }
  }

  Future<void> save(UserSchedule item, {required bool creating}) async {
    final data = state.asData?.value;
    if (data == null) throw const ApiException('请先刷新课表。');
    if (item.title.trim().isEmpty || item.z.isEmpty) {
      throw const ApiException('请填写标题并至少选择一周。');
    }
    if (data.agendas.any(
      (s) =>
          (creating || s.id != item.id) &&
          s.x == item.x &&
          s.y == item.y &&
          s.z.any(item.z.contains),
    )) {
      throw const ApiException('该时段已有自定义日程，请调整星期、节次或周次。');
    }
    await _write((repo, token) => repo.save(token, item, creating: creating));
  }

  Future<void> delete(UserSchedule item) =>
      _write((repo, token) => repo.delete(token, item.id));

  Future<void> _write(
    Future<void> Function(ScheduleRepository, String) action,
  ) async {
    if (_writing) throw const ApiException('正在保存日程，请稍候。');
    if (_uncertainWrite) throw const ApiException('上次操作结果未明，请先刷新核对日程，避免重复提交。');
    final session = ref.read(authProvider).asData?.value;
    final token = session?.courseToken;
    if (token == null) throw const ApiException('课表未连接，请重新登录。');
    _writing = true;
    final generation = _generation;
    final repo = ref.read(scheduleRepositoryProvider);
    try {
      await action(repo, token);
    } on ApiException catch (error) {
      // A timeout/transport/parse failure may happen after the server commits.
      if (ref.mounted && generation == _generation && error.code == null) {
        _uncertainWrite = true;
        throw ApiException(
          '${error.message}\n操作可能已生效，请关闭编辑框后刷新核对，避免重复提交。',
          statusCode: error.statusCode,
        );
      }
      rethrow;
    } finally {
      if (ref.mounted && generation == _generation) _writing = false;
    }
    if (!ref.mounted ||
        !identical(session, ref.read(authProvider).asData?.value)) {
      return;
    }
    await refresh();
    if (ref.mounted &&
        identical(session, ref.read(authProvider).asData?.value) &&
        state.hasError) {
      final error = state.error;
      state = AsyncError(
        ApiException(
          '操作已成功，课表刷新失败。请刷新查看，勿重复提交。',
          code: error is ApiException ? error.code : null,
          statusCode: error is ApiException ? error.statusCode : null,
        ),
        StackTrace.current,
      );
    }
  }
}
