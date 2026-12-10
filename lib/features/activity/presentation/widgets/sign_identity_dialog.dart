import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../app/providers/core_providers.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../auth/data/models/auth_session.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../profile/presentation/providers/user_provider.dart';
import '../../data/models/activity_sign_status.dart';
import '../../domain/sign_identity_code.dart';
import '../providers/sign_authorization_runner.dart';

/// Short-lived identity code shown when the organizer must authorize a sign.
class SignIdentityDialog extends ConsumerStatefulWidget {
  const SignIdentityDialog({
    super.key,
    required this.session,
    required this.signId,
    required this.message,
  });
  final AuthSession session;
  final int signId;
  final String message;

  @override
  ConsumerState<SignIdentityDialog> createState() => _SignIdentityDialogState();
}

class _SignIdentityDialogState extends ConsumerState<SignIdentityDialog>
    with WidgetsBindingObserver {
  Timer? _timer;
  CancelToken? _cancel;
  bool _active = true;
  bool _querying = false;
  int _ticks = 0;
  String? _code;
  String? _error;
  int? _userId;
  String? _name;
  int _offset = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _prepare();
  }

  bool get _current =>
      mounted &&
      _active &&
      identical(widget.session, ref.read(authProvider).asData?.value);

  Future<void> _prepare() async {
    try {
      final user = await ref.read(currentUserProvider.future);
      if (!_current) return;
      if (user == null ||
          user.openId != widget.session.openId ||
          user.userId == null ||
          user.name == null) {
        setState(() => _error = '无法确认当前用户身份，请刷新个人资料后重试。');
        return;
      }
      _userId = user.userId;
      _name = user.name;
      _offset = ref.read(dioClientProvider).activityServerClock.offsetMs;
      _refreshCode();
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!_current) return;
        _ticks++;
        if (_ticks % 3 == 0) _check();
        if (_ticks >= 10) {
          _refreshCode();
          _ticks = 1;
        }
      });
    } catch (_) {
      if (_current) setState(() => _error = '无法读取个人资料，请稍后重试。');
    }
  }

  void _refreshCode() {
    try {
      final value = SignIdentityCode().encode(
        userId: _userId!,
        name: _name!,
        correctedTimeMs: DateTime.now().millisecondsSinceEpoch + _offset,
      );
      if (_current) setState(() => _code = value);
    } catch (_) {
      if (_current) {
        setState(() {
          _code = null;
          _error = '无法生成身份码。';
        });
      }
    }
  }

  Future<void> _check() async {
    if (!_current || _querying) return;
    _querying = true;
    final cancel = CancelToken();
    _cancel = cancel;
    try {
      final result = await ref
          .read(signAuthorizationRunnerProvider)
          .query(
            signId: widget.signId,
            isActive: () => _current,
            cancelToken: cancel,
          );
      if (!_current) return;
      if (result.kind == SignAuthorizationQueryKind.observed &&
          result.observation?.authorizedBranch == true) {
        _finish(result.observation);
      }
    } finally {
      _querying = false;
      if (identical(_cancel, cancel)) _cancel = null;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _finish(null);
    }
  }

  void _finish(SignAuthorizationObservation? result) {
    if (!_active) return;
    _active = false;
    _timer?.cancel();
    _cancel?.cancel();
    if (mounted) Navigator.of(context).pop(result);
  }

  @override
  void dispose() {
    _active = false;
    _timer?.cancel();
    _cancel?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authProvider, (_, next) {
      if (!identical(widget.session, next.asData?.value)) {
        _active = false;
        _timer?.cancel();
        _cancel?.cancel();
        final route = ModalRoute.of(context);
        if (route != null && route.isActive) {
          Navigator.of(context).removeRoute(route);
        }
      }
    });
    return AlertDialog(
      title: const Text('请负责人扫码授权'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.message.trim().isNotEmpty) Text(widget.message),
            const SizedBox(height: AppSpacing.space2),
            const Text('请向活动负责人出示身份码。授权状态会自动查询。'),
            const SizedBox(height: AppSpacing.space3),
            if (_error != null)
              Text(_error!)
            else if (_code == null)
              const Center(child: CircularProgressIndicator())
            else
              Center(
                child: SizedBox(
                  width: 200,
                  height: 200,
                  child: QrImageView(
                    data: _code!,
                    backgroundColor: Colors.white,
                  ),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => _finish(null), child: const Text('关闭')),
      ],
    );
  }
}
