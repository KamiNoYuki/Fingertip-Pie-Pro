import 'package:dio/dio.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart' show ImageSource;

import '../../../../app/theme/proto_tokens.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/widgets/content_width.dart';
import '../../../../shared/widgets/foundation/foundation.dart';
import '../../../../shared/widgets/proto_icon.dart';
import '../../../auth/data/models/auth_session.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/sign_out_evaluation_rule.dart';
import '../../domain/activity_sign_out.dart';
import '../providers/activity_sign_out_provider.dart';
import '../providers/activity_sign_status_provider.dart';
import '../providers/sign_out_evaluation_provider.dart';
import '../providers/pending_sign_out_provider.dart';
import '../providers/sign_history_provider.dart';

class SignOutEvaluationPage extends ConsumerWidget {
  const SignOutEvaluationPage({
    super.key,
    required this.query,
    this.originatingSession,
  });
  final SignOutEvaluationRuleQuery query;
  final AuthSession? originatingSession;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (originatingSession != null &&
        !identical(originatingSession, ref.watch(authProvider).asData?.value)) {
      return Scaffold(
        appBar: AppBar(
          title: const Text(
            '活动评价',
            style: TextStyle(
              fontFamily: ProtoTokens.fontFamily,
              fontSize: 16,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.32,
            ),
          ),
        ),
        body: const Center(child: Text('登录状态已改变，请返回活动重新查看。')),
      );
    }
    final rules = ref.watch(signOutEvaluationRulesProvider(query));
    final tokens = context.protoTokens;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '活动评价',
          style: TextStyle(
            fontFamily: ProtoTokens.fontFamily,
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.32,
          ),
        ),
      ),
      body: Container(
        color: tokens.pfBg,
        child: ContentWidth(
          maxWidth: 580,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            children: [
              rules.when(
                skipLoadingOnRefresh: false,
                skipError: false,
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => AppErrorState(
                  message: error is ApiException ? error.message : '评价项目加载失败。',
                  onRetry: () =>
                      ref.invalidate(signOutEvaluationRulesProvider(query)),
                ),
                data: (preparation) =>
                    preparation.rules.isEmpty &&
                        preparation.submissionQuery == null
                    ? const ProtoPfEmptyState(
                        icon: 'activity',
                        heading: '暂无评价项目',
                      )
                    : _EvaluationFields(
                        key: ObjectKey(preparation),
                        rules: preparation.rules,
                        submissionQuery: preparation.submissionQuery,
                        session: originatingSession,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SignOutEvaluationRouteContext {
  const SignOutEvaluationRouteContext({
    required this.query,
    required this.session,
  });
  final SignOutEvaluationRuleQuery query;
  final AuthSession session;
}

class _EvaluationFields extends ConsumerStatefulWidget {
  const _EvaluationFields({
    super.key,
    required this.rules,
    this.submissionQuery,
    this.session,
  });
  final List<SignOutEvaluationRule> rules;
  final SignOutEvaluationRuleQuery? submissionQuery;
  final AuthSession? session;

  @override
  ConsumerState<_EvaluationFields> createState() => _EvaluationFieldsState();
}

class _EvaluationFieldsState extends ConsumerState<_EvaluationFields>
    with WidgetsBindingObserver {
  final _stars = <int, int>{};
  final _messageControllers = <int, TextEditingController>{};
  XFile? _workFile;
  SignOutWork? _uploadedWork;
  bool _workIsImage = false;
  bool _choosingWork = false;
  CancelToken? _uploadCancel;
  bool _working = false;
  bool _leftForeground = false;
  bool _foreground = true;
  SignOutSubmitKind? _result;
  String? _notice;

  @override
  void initState() {
    super.initState();
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _foreground = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    _leftForeground = !_foreground;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _uploadCancel?.cancel();
    for (final controller in _messageControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final foreground = state == AppLifecycleState.resumed;
    if (!foreground && !_choosingWork) _uploadCancel?.cancel();
    setState(() {
      _foreground = foreground;
      if (!foreground && !_choosingWork) _leftForeground = true;
    });
  }

  Future<void> _chooseWork([ImageSource? source]) async {
    if (_choosingWork || _working || !_foreground || _leftForeground) return;
    setState(() {
      _choosingWork = true;
      _notice = null;
    });
    try {
      final file = await ref.read(signOutWorkPickerProvider)(source);
      if (!mounted || file == null || _leftForeground) return;
      setState(() {
        _workFile = file;
        _workIsImage = source != null;
        _uploadedWork = null;
      });
    } catch (_) {
      if (mounted) setState(() => _notice = '无法选择作品，请检查权限后重试。');
    } finally {
      if (mounted) setState(() => _choosingWork = false);
    }
  }

  void _removeWork() => setState(() {
    _workFile = null;
    _uploadedWork = null;
  });

  Future<void> _submit() async {
    final query = widget.submissionQuery;
    final session = widget.session;
    if (_working ||
        _choosingWork ||
        !_foreground ||
        query == null ||
        session == null ||
        _leftForeground ||
        !identical(session, ref.read(authProvider).asData?.value)) {
      return;
    }
    if (widget.rules.any((rule) => rule.type != 1 && rule.type != 2)) {
      setState(() => _notice = '存在暂不支持的评价项目，请在小程序中完成签退。');
      return;
    }
    if (widget.rules.map((rule) => rule.id).toSet().length !=
        widget.rules.length) {
      setState(() => _notice = '评价项目重复，请返回活动后重试。');
      return;
    }
    if (widget.rules.any(
      (rule) => rule.type == 1 && !_stars.containsKey(rule.id),
    )) {
      setState(() => _notice = '请为每个评分项目选择星级。');
      return;
    }
    if (widget.rules.any(
      (rule) =>
          rule.type == 2 &&
          (_messageControllers[rule.id]?.text.trim().isEmpty ?? true),
    )) {
      setState(() => _notice = '请填写每项评价留言。');
      return;
    }
    if (_messageControllers.values.any((field) => field.text.length > 500)) {
      setState(() => _notice = '每项评价留言最多 500 字。');
      return;
    }
    final workFile = _workFile;
    if (query.isEnrolled == 1 && workFile == null) {
      setState(() => _notice = '请选择需要提交的签退作品。');
      return;
    }
    final answers = [
      for (final rule in widget.rules)
        SignOutAnswer(
          rule: rule,
          star: rule.type == 1 ? _stars[rule.id] : null,
          content: rule.type == 2 ? _messageControllers[rule.id]!.text : null,
        ),
    ];
    setState(() {
      _working = true;
      _notice = null;
    });
    bool current() =>
        mounted &&
        _foreground &&
        !_leftForeground &&
        (ModalRoute.isCurrentOf(context) ?? true) &&
        identical(session, ref.read(authProvider).asData?.value);
    final controller = ref.read(activitySignOutProvider.notifier);
    var submissionQuery = query;
    if (workFile != null) {
      final cancel = _uploadCancel = CancelToken();
      try {
        final work =
            _uploadedWork ??
            await controller.uploadWork(
              workFile,
              isImage: _workIsImage,
              canSend: current,
              cancelToken: cancel,
            );
        if (!current()) return;
        _uploadedWork = work;
        submissionQuery = query.withWork(work);
      } catch (error) {
        if (mounted && _foreground && !_leftForeground) {
          setState(
            () => _notice = error is ApiException
                ? error.message
                : '无法上传作品，请重新选择。',
          );
        }
        return;
      } finally {
        _uploadCancel = null;
        if (mounted) setState(() => _working = false);
      }
    }
    if (!current()) return;
    if (!_working) setState(() => _working = true);
    final result = await controller.submit(
      SignOutSubmission(query: submissionQuery, answers: answers),
      canSend: current,
    );
    if (!mounted) return;
    ref.invalidate(activitySignButtonProvider('${query.activityId}'));
    ref.invalidate(activitySignOutCheckProvider('${query.activityId}'));
    ref.invalidate(activitySignRecordsProvider('${query.activityId}'));
    ref.invalidate(mySignOutEvaluationProvider(query.activityId));
    ref.invalidate(pendingSignOutProvider);
    ref.invalidate(signHistoryPageProvider);
    ref.invalidate(signBatchesProvider);
    setState(() {
      _working = false;
      _result = result.kind;
      _notice = switch (result.kind) {
        SignOutSubmitKind.succeeded => '签退成功。',
        SignOutSubmitKind.uncertain =>
          '${result.message ?? '未收到明确结果。'} 签退结果待确认，请查询记录。',
        SignOutSubmitKind.blocked => result.message ?? '当前无法提交，请重新检查。',
      };
    });
  }

  Widget _workInput() {
    final enabled =
        !_working &&
        !_choosingWork &&
        _foreground &&
        !_leftForeground &&
        _result != SignOutSubmitKind.succeeded &&
        _result != SignOutSubmitKind.uncertain;
    final mobile =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    return Padding(
      padding: const EdgeInsets.only(top: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('签退作品（必填）', style: Theme.of(context).textTheme.titleSmall),
          if (_workFile case final file?) Text(file.name),
          Wrap(
            spacing: 8,
            children: [
              TextButton(
                onPressed: enabled ? () => _chooseWork() : null,
                child: const Text('选择文件'),
              ),
              if (mobile) ...[
                TextButton(
                  onPressed: enabled
                      ? () => _chooseWork(ImageSource.gallery)
                      : null,
                  child: const Text('相册'),
                ),
                TextButton(
                  onPressed: enabled
                      ? () => _chooseWork(ImageSource.camera)
                      : null,
                  child: const Text('拍照'),
                ),
              ],
              if (_workFile != null)
                TextButton(
                  onPressed: enabled ? _removeWork : null,
                  child: const Text('移除作品'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    final session = widget.session;
    final query = widget.submissionQuery;
    final guard = session == null || query == null
        ? null
        : ref.watch(
            activitySignOutProvider.select(
              (state) =>
                  state[(session.openId, query.activityId, query.signId)],
            ),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.submissionQuery == null)
          const ProtoPfInfoBox(
            icon: 'info',
            text: '评价项目仅供预览，当前页面暂不能提交。返回签退情况，按活动要求继续。',
          ),
        if (_leftForeground && _result == null)
          const ProtoPfInfoBox(
            icon: 'info',
            text: '页面已离开前台，请返回活动重新检查签退。',
            error: true,
          ),
        if (widget.rules.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: tokens.pfCard,
              border: Border.all(color: tokens.pfLine),
              borderRadius: BorderRadius.circular(11),
              boxShadow: [
                BoxShadow(
                  color: tokens.pfShadow,
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < widget.rules.length; i++)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: i < widget.rules.length - 1
                            ? BorderSide(color: tokens.pfLine)
                            : BorderSide.none,
                      ),
                    ),
                    child: _RuleItem(
                      rule: widget.rules[i],
                      onStar: (value) =>
                          setState(() => _stars[widget.rules[i].id] = value),
                      messageController: _messageControllers.putIfAbsent(
                        widget.rules[i].id,
                        TextEditingController.new,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        if (widget.submissionQuery?.isEnrolled == 1) _workInput(),
        if (guard != null && !_working && _notice == null)
          const ProtoPfInfoBox(icon: 'info', text: '该批次已提交或正在处理，请查询签退记录。'),
        if (_notice != null)
          ProtoPfInfoBox(
            icon: 'info',
            text: _notice!,
            error: _result != SignOutSubmitKind.succeeded,
          ),
        if (widget.submissionQuery != null)
          Padding(
            padding: const EdgeInsets.only(top: 15),
            child: ProtoDetailButton.primary(
              flex: false,
              label: _working ? '正在提交…' : '提交评价并签退',
              onPressed:
                  _working ||
                      _choosingWork ||
                      !_foreground ||
                      guard != null ||
                      _leftForeground ||
                      _result == SignOutSubmitKind.succeeded ||
                      _result == SignOutSubmitKind.uncertain
                  ? null
                  : _submit,
            ),
          ),
      ],
    );
  }
}

/// 单条评价项目（08 评价 sheet 的项目行：名称 12 w600 +
// 星级行 / 留言框 / 不支持提示）。
class _RuleItem extends StatelessWidget {
  const _RuleItem({
    required this.rule,
    required this.onStar,
    required this.messageController,
  });

  final SignOutEvaluationRule rule;
  final ValueChanged<int> onStar;
  final TextEditingController messageController;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          rule.itemName,
          style: TextStyle(
            fontFamily: ProtoTokens.fontFamily,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: tokens.pfText,
          ),
        ),
        if (rule.type == 1)
          _StarRating(itemName: rule.itemName, onChanged: onStar)
        else if (rule.type == 2)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: ProtoSheetTextField(
              controller: messageController,
              hint: '填写评价（必填）',
              maxLength: 500,
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              '此评价项目暂不支持，请在小程序中填写。',
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 12,
                color: tokens.pfMuted,
              ),
            ),
          ),
      ],
    );
  }
}

/// 星级选择（08 评价 sheet：5 星 24px、34px 点击区、文案随选择变
// 「已选 N 星 · 评价项目及规则以实际活动为准」，默认
// 「请选择评分；评价项目及规则以实际活动为准」）。
class _StarRating extends StatefulWidget {
  const _StarRating({required this.itemName, required this.onChanged});
  final String itemName;
  final ValueChanged<int> onChanged;

  @override
  State<_StarRating> createState() => _StarRatingState();
}

class _StarRatingState extends State<_StarRating> {
  int _value = 0;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(
            children: [
              for (var n = 1; n <= 5; n++)
                SizedBox(
                  width: 34,
                  height: 34,
                  child: IconButton(
                    padding: const EdgeInsets.all(5),
                    onPressed: () {
                      setState(() => _value = n);
                      widget.onChanged(n);
                    },
                    tooltip: '${widget.itemName} $n 星',
                    icon: ProtoIcon(
                      n <= _value ? 'starFilled' : 'star',
                      size: 24,
                      color: tokens.pfStar,
                    ),
                  ),
                ),
            ],
          ),
        ),
        Text(
          _value == 0
              ? '请选择评分；评价项目及规则以实际活动为准'
              : '已选 $_value 星 · 评价项目及规则以实际活动为准',
          style: TextStyle(
            fontFamily: ProtoTokens.fontFamily,
            fontSize: 10,
            color: tokens.pfMuted,
          ),
        ),
      ],
    );
  }
}
