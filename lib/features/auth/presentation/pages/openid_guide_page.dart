import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/theme/proto_tokens.dart';
import '../../../../core/widgets/content_width.dart';
import '../../../../shared/widgets/foundation/foundation.dart';
import '../../data/repositories/openid_guide_repository.dart';

final openIdGuideProvider = FutureProvider.autoDispose
    .family<OpenIdGuide, bool>((ref, force) {
      final cancellation = CancelToken();
      ref.onDispose(cancellation.cancel);
      return ref
          .watch(openIdGuideRepositoryProvider)
          .load(force: force, cancelToken: cancellation);
    }, retry: (_, _) => null);

class OpenIdGuidePage extends ConsumerStatefulWidget {
  const OpenIdGuidePage({super.key});

  @override
  ConsumerState<OpenIdGuidePage> createState() => _OpenIdGuidePageState();
}

class _OpenIdGuidePageState extends ConsumerState<OpenIdGuidePage> {
  bool _force = false;

  void _refresh() {
    if (_force) {
      ref.invalidate(openIdGuideProvider(true));
    } else {
      setState(() => _force = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final guide = ref.watch(openIdGuideProvider(_force));
    final tokens = context.protoTokens;
    return Scaffold(
      backgroundColor: tokens.detailView,
      appBar: AppBar(
        centerTitle: true,
        title: const Text('OpenID 获取教程'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: '刷新教程',
            onPressed: guide.isLoading ? null : _refresh,
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ContentWidth(
          maxWidth: 580,
          child: guide.when(
            skipLoadingOnRefresh: false,
            loading: () => const Center(child: AppLoading()),
            error: (error, _) => AppErrorState(
              title: '教程暂时无法加载',
              message:
                  error is DioException &&
                      error.type == DioExceptionType.connectionError
                  ? '当前无法连接网络，请连接后重试。'
                  : '请检查网络后重试。',
              onRetry: _refresh,
            ),
            data: (document) => _buildArticle(context, document),
          ),
        ),
      ),
    );
  }

  Widget _buildArticle(BuildContext context, OpenIdGuide document) {
    final tokens = context.protoTokens;
    final theme = Theme.of(context);
    final base = MarkdownStyleSheet.fromTheme(theme);
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 36),
      children: [
        if (document.showingSavedCopy)
          const Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: Text('暂时无法更新，正在显示上次加载的教程。'),
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Container(
            width: 30,
            height: 3,
            margin: const EdgeInsets.only(bottom: 15),
            decoration: BoxDecoration(
              color: tokens.gold,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ),
        SelectionArea(
          child: MarkdownBody(
            data: document.markdown,
            styleSheet: base.copyWith(
              h1: base.h1?.copyWith(
                fontSize: 26,
                height: 1.28,
                fontWeight: FontWeight.w700,
              ),
              h2: base.h2?.copyWith(
                fontSize: 18,
                height: 1.45,
                fontWeight: FontWeight.w600,
              ),
              h2Padding: const EdgeInsets.only(top: 16, bottom: 4),
              p: base.p?.copyWith(fontSize: 16, height: 1.72),
              a: base.a?.copyWith(color: tokens.settingsModalAccent),
            ),
            imageBuilder: (uri, _, alt) {
              final resolved = OpenIdGuideRepository.source.resolveUri(uri);
              final fallback = Text(
                alt == null || alt.isEmpty ? '图片加载失败' : '图片加载失败 · $alt',
              );
              if (resolved.scheme != 'https') return fallback;
              return ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: CachedNetworkImage(
                  imageUrl: resolved.toString(),
                  placeholder: (_, _) =>
                      const AppLoading(variant: AppLoadingVariant.inline),
                  errorWidget: (_, _, _) => fallback,
                  imageBuilder: (context, image) => Image(
                    image: image,
                    semanticLabel: alt,
                    fit: BoxFit.contain,
                  ),
                ),
              );
            },
            onTapLink: (_, href, _) {
              if (href != null) _openLink(href);
            },
          ),
        ),
      ],
    );
  }

  Future<void> _openLink(String href) async {
    final relative = Uri.tryParse(href);
    final resolved = relative == null
        ? null
        : OpenIdGuideRepository.source.resolveUri(relative);
    if (resolved != null &&
        const {'https', 'mailto'}.contains(resolved.scheme)) {
      try {
        if (await launchUrl(resolved, mode: LaunchMode.externalApplication)) {
          return;
        }
      } catch (_) {
        // Opening the document stays independent of the external link handler.
      }
    }
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('无法打开此链接')));
    }
  }
}
