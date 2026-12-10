import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_radius.dart';
import '../../../app/theme/app_spacing.dart';
import 'app_button.dart';
import 'app_icon.dart';
import 'state_artwork.dart';

enum AppLoadingVariant { page, inline }

class AppLoading extends StatelessWidget {
  const AppLoading({super.key, this.variant = AppLoadingVariant.page});

  final AppLoadingVariant variant;

  @override
  Widget build(BuildContext context) {
    final indicator = variant == AppLoadingVariant.page
        ? const CircularProgressIndicator()
        : const SizedBox(
            width: AppLoadingMetrics.inlineSize,
            height: AppLoadingMetrics.inlineSize,
            child: CircularProgressIndicator(
              strokeWidth: AppLoadingMetrics.inlineStrokeWidth,
            ),
          );
    return Semantics(
      label: '正在加载',
      liveRegion: true,
      child: variant == AppLoadingVariant.page
          ? Center(child: indicator)
          : indicator,
    );
  }
}

enum AppSkeletonVariant { rectangular, card, text }

class AppSkeleton extends StatelessWidget {
  const AppSkeleton({
    super.key,
    this.variant = AppSkeletonVariant.rectangular,
    this.width,
    this.height,
  });

  final AppSkeletonVariant variant;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final metrics = switch (variant) {
      AppSkeletonVariant.rectangular => (
        width: width ?? AppSkeletonMetrics.rectangularWidth,
        height: height ?? AppSkeletonMetrics.rectangularHeight,
      ),
      AppSkeletonVariant.card => (
        width: width,
        height: height ?? AppSkeletonMetrics.cardHeight,
      ),
      AppSkeletonVariant.text => (
        width: width ?? AppSkeletonMetrics.textWidth,
        height: height ?? AppSkeletonMetrics.textHeight,
      ),
    };
    return Semantics(
      label: '内容加载中',
      child: Container(
        width: metrics.width,
        height: metrics.height,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceSubtle,
          borderRadius: BorderRadius.circular(
            variant == AppSkeletonVariant.card
                ? AppRadius.card
                : AppRadius.small,
          ),
        ),
      ),
    );
  }
}

class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    this.icon,
    required this.title,
    this.description,
    this.actionLabel,
    this.onAction,
  });

  final IconData? icon;
  final String title;
  final String? description;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.space8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            AppIcon(
              icon!,
              size: AppIconSize.large,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: AppSpacing.space3),
          ] else ...[
            // 未传图标时用原型空态插画（批 1 G11；有图标的调用方保持原样）。
            const StateArtwork(isError: false),
            const SizedBox(height: AppSpacing.space3),
          ],
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          if (description != null) ...[
            const SizedBox(height: AppSpacing.space2),
            Text(
              description!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: AppSpacing.space4),
            AppButton(
              label: actionLabel!,
              variant: AppButtonVariant.outlined,
              onPressed: onAction,
            ),
          ],
        ],
      ),
    ),
  );
}

class AppErrorState extends StatelessWidget {
  const AppErrorState({
    super.key,
    required this.message,
    this.title = '加载失败',
    this.onRetry,
    this.retryLabel = '重试',
  });

  final String title;
  final String message;
  final VoidCallback? onRetry;
  final String retryLabel;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.space8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 失败态用原型插画（批 1 G11），替代旧的 Material 错误图标。
            const StateArtwork(isError: true),
            const SizedBox(height: AppSpacing.space3),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.space2),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: colors.onSurfaceVariant),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: AppSpacing.space4),
              AppButton(
                label: retryLabel,
                variant: AppButtonVariant.outlined,
                onPressed: onRetry,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

abstract final class AppLoadingMetrics {
  static const inlineSize = 20.0;
  static const inlineStrokeWidth = 2.0;
}

abstract final class AppSkeletonMetrics {
  static const rectangularWidth = 160.0;
  static const rectangularHeight = 48.0;
  static const cardHeight = 120.0;
  static const textWidth = 180.0;
  static const textHeight = 16.0;
}
