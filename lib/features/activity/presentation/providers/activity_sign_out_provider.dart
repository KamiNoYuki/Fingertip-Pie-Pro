import 'package:dio/dio.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart' show ImagePicker, ImageSource;

import '../../../../core/network/api_exception.dart';
import '../../../../core/network/api_result.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/sign_out_evaluation_rule.dart';
import '../../domain/activity_sign_out.dart';
import 'activity_provider.dart';

final signOutWorkPickerProvider =
    Provider<Future<XFile?> Function(ImageSource?)>(
      (ref) =>
          (source) => source == null
          ? openFile()
          : ImagePicker().pickImage(source: source, requestFullMetadata: false),
    );

final activitySignOutProvider =
    NotifierProvider<
      ActivitySignOutController,
      Map<(String, int, int), SignOutSubmitKind>
    >(ActivitySignOutController.new);

/// In-process protection survives page disposal and account switches.
/// A successful or ambiguous write remains blocked until the process ends.
class ActivitySignOutController
    extends Notifier<Map<(String, int, int), SignOutSubmitKind>> {
  @override
  Map<(String, int, int), SignOutSubmitKind> build() => const {};

  Future<SignOutWork> uploadWork(
    XFile file, {
    required bool isImage,
    required bool Function() canSend,
    required CancelToken cancelToken,
  }) async {
    final session = ref.read(authProvider).asData?.value;
    if (session == null || session.jwtToken.isEmpty || !canSend()) {
      throw const ApiException('登录状态或签退条件不可用。');
    }
    final length = await file.length();
    if (length <= 0 || length > 5 * 1024 * 1024) {
      throw const ApiException('请选择大小不超过 5 MB 的非空作品。');
    }
    bool current() =>
        ref.mounted &&
        identical(session, ref.read(authProvider).asData?.value) &&
        canSend();
    if (!current()) throw const ApiException('签退页面已不可用。');
    final result = await ref
        .read(activityRepositoryProvider)
        .uploadSignOutWork(
          file: MultipartFile.fromStream(
            file.openRead,
            length,
            filename: file.name,
          ),
          name: file.name,
          isImage: isImage,
          tokenGuard: (token) => current() && token == session.jwtToken,
          cancelToken: cancelToken,
        );
    if (!current()) throw const ApiException('签退页面已不可用。');
    return switch (result) {
      Success(:final data) => data,
      Failure(:final exception) => throw exception,
    };
  }

  Future<SignOutSubmitResult> submit(
    SignOutSubmission request, {
    required bool Function() canSend,
  }) async {
    final session = ref.read(authProvider).asData?.value;
    if (session == null || session.jwtToken.isEmpty || !canSend()) {
      return const SignOutSubmitResult(
        SignOutSubmitKind.blocked,
        message: '登录状态或签退条件不可用。',
      );
    }
    final key = (
      session.openId,
      request.query.activityId,
      request.query.signId,
    );
    if (state.containsKey(key)) {
      return const SignOutSubmitResult(
        SignOutSubmitKind.blocked,
        message: '该签退正在处理或结果待确认，请查询记录。',
      );
    }
    // An in-flight write is guarded like an ambiguous result.
    state = Map.unmodifiable({...state, key: SignOutSubmitKind.uncertain});
    final result = await ref
        .read(activityRepositoryProvider)
        .submitSignOut(
          request,
          tokenGuard: (token) =>
              ref.mounted &&
              identical(session, ref.read(authProvider).asData?.value) &&
              canSend() &&
              token == session.jwtToken,
        );
    if (!ref.mounted) {
      return const SignOutSubmitResult(
        SignOutSubmitKind.uncertain,
        message: '签退结果待确认，请查询记录。',
      );
    }
    final next = {...state};
    if (result.kind == SignOutSubmitKind.blocked) {
      next.remove(key);
    } else {
      next[key] = result.kind;
    }
    state = Map.unmodifiable(next);
    if (!identical(session, ref.read(authProvider).asData?.value)) {
      return const SignOutSubmitResult(
        SignOutSubmitKind.blocked,
        message: '登录状态已改变，请重新查询签退记录。',
      );
    }
    return result;
  }
}
