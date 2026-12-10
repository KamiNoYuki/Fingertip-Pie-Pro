import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/api_result.dart';
import '../../../auth/data/models/auth_session.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../profile/presentation/providers/user_provider.dart';
import '../../data/models/enrollment_type.dart';
import '../../data/models/enrollment_verification.dart';
import '../../domain/activity_registration_choices.dart';
import '../../domain/site_registration_qr.dart';
import '../../domain/site_registration_result.dart';
import '../providers/activity_provider.dart';
import '../providers/activity_registration_submission_provider.dart';

class SiteRegistrationContext {
  const SiteRegistrationContext(this.qr, this.session);
  final SiteRegistrationQr qr;
  final AuthSession session;
}

class SiteRegistrationPage extends ConsumerStatefulWidget {
  const SiteRegistrationPage({super.key, required this.context});
  final SiteRegistrationContext context;
  @override
  ConsumerState<SiteRegistrationPage> createState() =>
      _SiteRegistrationPageState();
}

class _SiteRegistrationPageState extends ConsumerState<SiteRegistrationPage>
    with WidgetsBindingObserver {
  EnrollmentTypeInfo? _rules;
  List<EnrollmentChoice> _choices = [];
  int? _selectedRole;
  bool _loading = true,
      _submitting = false,
      _foreground = true,
      _dialog = false;
  int _generation = 0;
  String? _error, _result;

  bool get _current =>
      mounted &&
      _foreground &&
      identical(widget.context.session, ref.read(authProvider).asData?.value);
  bool _guard(String? token) =>
      _current && token == widget.context.session.jwtToken;
  @override
  void initState() {
    super.initState();
    final state = WidgetsBinding.instance.lifecycleState;
    _foreground = state == null || state == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) {
      _generation++;
      if (_loading && mounted) {
        setState(() {
          _loading = false;
          _error = '页面已切换，请重新加载现场报名信息。';
        });
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final current = ModalRoute.isCurrentOf(context) ?? true;
    if (!current && !_dialog && (_loading || _submitting)) _generation++;
  }

  @override
  void dispose() {
    _generation++;
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<EnrollmentTypeInfo> _readRules(int generation) async {
    final repo = ref.read(activityRepositoryProvider);
    bool valid(String? token) => generation == _generation && _guard(token);
    final open = await repo.checkSiteRegistration(
      widget.context.qr.payload,
      tokenGuard: valid,
    );
    if (!_current || generation != _generation) {
      throw const ApiException('页面或登录状态已变化。');
    }
    switch (open) {
      case Success(data: false):
        throw const ApiException('现场报名已关闭，请联系组织者。');
      case Failure(:final exception):
        throw exception;
      case Success():
        break;
    }
    final rules = await repo.fetchEnrollmentType(
      '${widget.context.qr.activityId}',
      tokenGuard: valid,
    );
    if (!_current || generation != _generation) {
      throw const ApiException('页面或登录状态已变化。');
    }
    return switch (rules) {
      Success(:final data) => data,
      Failure(:final exception) => throw exception,
    };
  }

  Future<void> _load() async {
    final generation = _generation;
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final rules = await _readRules(generation);
      final choices = registrationChoices(rules.ruleVoList)
          .where((choice) => choice.enrollWay == 1)
          .toList();
      if (choices.isEmpty) throw const ApiException('当前没有可用的个人现场报名方式。');
      if (!_current || generation != _generation) return;
      setState(() {
        _rules = rules;
        _choices = choices;
        _selectedRole = choices.length == 1 ? choices.single.option.role : null;
      });
    } catch (error) {
      if (_current && generation == _generation) {
        setState(
          () => _error = error is ApiException ? error.message : '现场报名信息加载失败。',
        );
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _submit() async {
    final role = _selectedRole;
    final session = widget.context.session;
    final id = widget.context.qr.activityId;
    final initialRules = _rules;
    if (!_current ||
        _submitting ||
        role == null ||
        initialRules?.plate == null) {
      return;
    }
    final submissions = ref.read(
      activityRegistrationSubmissionProvider.notifier,
    );
    var operation = submissions.acquire(session.openId, '$id');
    if (operation == null) {
      setState(() => _result = '该活动报名正在处理或结果待确认。');
      return;
    }
    final generation = _generation;
    var sent = false;
    setState(() {
      _submitting = true;
      _result = null;
    });
    bool valid(String? token) => generation == _generation && _guard(token);
    try {
      final fresh = await _readRules(generation);
      final choices = registrationChoices(fresh.ruleVoList)
          .where((c) => c.enrollWay == 1)
          .toList();
      if (fresh.plate != initialRules!.plate ||
          !choices.any((c) => c.option.role == role)) {
        throw const ApiException('报名规则已变化，请刷新后重试。');
      }
      if (fresh.plate != 3) {
        final user = await ref.read(currentUserProvider.future);
        if (!valid(session.jwtToken) ||
            user?.openId != session.openId ||
            user?.userId == null) {
          throw const ApiException('无法确认当前用户身份。');
        }
        final verification = await ref
            .read(activityRepositoryProvider)
            .verifySiteRegistration(
              activityId: widget.context.qr.requestActivityId,
              role: role,
              enrollWay: 1,
              userId: user!.userId!,
              plate: fresh.plate!,
              tokenGuard: valid,
            );
        if (!valid(session.jwtToken)) throw const ApiException('页面或登录状态已变化。');
        final info = switch (verification) {
          Success(:final data) => data,
          Failure(:final exception) => throw exception,
        };
        if (!mounted) return;
        _dialog = true;
        final route = DialogRoute<bool>(
          context: context,
          builder: (_) => _SiteVerificationDialog(session: session, info: info),
        );
        final accepted = await Navigator.of(context).push(route);
        await route.completed;
        _dialog = false;
        if (accepted != true || !valid(session.jwtToken)) return;
      }
      final latest = await _readRules(generation);
      final latestChoices = registrationChoices(latest.ruleVoList)
          .where((choice) => choice.enrollWay == 1)
          .toList();
      if (latest.plate != fresh.plate ||
          !sameRegistrationChoiceRules(choices, latestChoices) ||
          !latestChoices.any((c) => c.option.role == role)) {
        throw const ApiException('报名规则已变化，请刷新后重试。');
      }
      if (!valid(session.jwtToken)) return;
      operation = submissions.update(
        session.openId,
        '$id',
        operation,
        RegistrationSubmissionPhase.submitting,
      );
      if (operation == null) return;
      sent = true;
      final outcome = await ref
          .read(activityRepositoryProvider)
          .submitSiteRegistration(
            activityId: widget.context.qr.requestActivityId,
            role: role,
            enrollWay: 1,
            tokenGuard: valid,
          );
      final phase = switch (outcome.kind) {
        SiteRegistrationResultKind.succeeded =>
          RegistrationSubmissionPhase.succeeded,
        SiteRegistrationResultKind.uncertain =>
          RegistrationSubmissionPhase.uncertain,
        SiteRegistrationResultKind.blocked => null,
      };
      operation = submissions.update(session.openId, '$id', operation, phase);
      if (_current && generation == _generation) {
        setState(
          () => _result = switch (outcome.kind) {
            SiteRegistrationResultKind.succeeded =>
              latest.examined != null && latest.examined != 0
                  ? '现场报名已提交，请查看审核结果。'
                  : '现场报名提交成功。',
            SiteRegistrationResultKind.uncertain =>
              outcome.message ?? '现场报名结果待确认。',
            SiteRegistrationResultKind.blocked => outcome.message ?? '当前无法提交。',
          },
        );
      }
    } catch (error) {
      if (_current && generation == _generation) {
        setState(
          () => _result = error is ApiException ? error.message : '现场报名暂不可用。',
        );
      }
    } finally {
      if (!sent && operation != null) {
        submissions.update(session.openId, '$id', operation, null);
      }
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authProvider).asData?.value;
    if (!identical(session, widget.context.session)) {
      return const Scaffold(body: Center(child: Text('登录状态已改变，请重新扫码。')));
    }
    final guard = ref.watch(
      activityRegistrationSubmissionProvider,
    )[(session!.openId, '${widget.context.qr.activityId}')];
    return Scaffold(
      appBar: AppBar(title: const Text('现场报名')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.pageRegular),
          children: [
            Text('活动编号：${widget.context.qr.activityId}'),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_error != null) ...[
              Text(_error!),
              TextButton(onPressed: _load, child: const Text('重试')),
            ] else ...[
              RadioGroup<int>(
                groupValue: _selectedRole,
                onChanged: (value) {
                  if (!_submitting) setState(() => _selectedRole = value);
                },
                child: Column(
                  children: [
                    for (final choice in _choices)
                      RadioListTile<int>(
                        title: Text(registrationRoleLabel(choice.option.role)),
                        value: choice.option.role,
                        enabled: !_submitting,
                      ),
                  ],
                ),
              ),
              FilledButton(
                onPressed: _selectedRole == null || _submitting || guard != null
                    ? null
                    : _submit,
                child: Text(_submitting ? '正在处理…' : '现场报名'),
              ),
              TextButton(
                onPressed: _submitting ? null : _load,
                child: const Text('刷新报名信息'),
              ),
            ],
            if (_result != null) Text(_result!),
            if (guard != null && !_submitting && _result == null)
              const Text('该活动报名正在处理或结果待确认，请查看报名记录。'),
          ],
        ),
      ),
    );
  }
}

class _SiteVerificationDialog extends ConsumerWidget {
  const _SiteVerificationDialog({required this.session, required this.info});
  final AuthSession session;
  final EnrollmentVerification info;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void close() {
      if (!context.mounted) return;
      final route = ModalRoute.of(context);
      if (route != null && route.isActive) {
        Navigator.of(context).removeRoute(route);
      }
    }

    ref.listen(authProvider, (_, next) {
      if (!identical(session, next.asData?.value)) close();
    });
    if (!identical(session, ref.watch(authProvider).asData?.value)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => close());
    }
    return AlertDialog(
      title: const Text('确认现场报名'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '预计得分：${info.expectedScore ?? '未提供'}\n预计扣分：${info.expectedReduceScore?.abs() ?? '未提供'}',
            ),
            for (final raw in info.userRuleVoList)
              if (raw is Map && raw['ruleName'] is String)
                Text(
                  '${raw['userName'] is String ? raw['userName'] : ''} ${raw['ruleName']}：${raw['actualScore'] ?? 0}',
                ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('取消'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('确认报名'),
        ),
      ],
    );
  }
}
