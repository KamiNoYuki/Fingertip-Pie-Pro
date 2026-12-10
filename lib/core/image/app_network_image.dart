import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import '../extensions/context_extensions.dart';
import 'app_image_cache_manager.dart';

typedef AppImagePlaceholderBuilder = Widget Function(BuildContext context);

/// The common entry point for remote images.
///
/// It combines Flutter's decoded-image memory cache with the app-wide disk
/// cache. Cache hits do not replay a fade animation. A changed URL (or an
/// explicit [cacheVersion]) gets a different cache entry.
class AppNetworkImage extends StatefulWidget {
  const AppNetworkImage({
    super.key,
    required this.imageUrl,
    this.cacheVersion,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.memCacheWidth,
    this.memCacheHeight,
    this.maxWidthDiskCache,
    this.maxHeightDiskCache,
    this.placeholderBuilder,
    this.fallbackIcon = Icons.broken_image_outlined,
  });

  final String? imageUrl;
  final Object? cacheVersion;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Alignment alignment;
  final int? memCacheWidth;
  final int? memCacheHeight;
  final int? maxWidthDiskCache;
  final int? maxHeightDiskCache;
  final AppImagePlaceholderBuilder? placeholderBuilder;
  final IconData fallbackIcon;

  /// Keeps the URL as the shared key unless the API provides a real image
  /// version. General record update times must not be passed as image versions.
  @visibleForTesting
  static String cacheKeyFor(String url, Object? version) {
    final normalizedUrl = url.trim();
    final normalizedVersion = '${version ?? ''}'.trim();
    return normalizedVersion.isEmpty
        ? normalizedUrl
        : '$normalizedUrl#version=$normalizedVersion';
  }

  @override
  State<AppNetworkImage> createState() => _AppNetworkImageState();
}

class _AppNetworkImageState extends State<AppNetworkImage> {
  static const _networkFadeDuration = Duration(milliseconds: 180);

  Future<bool>? _cacheLookup;

  @override
  void initState() {
    super.initState();
    _updateCacheLookup();
  }

  @override
  void didUpdateWidget(covariant AppNetworkImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl ||
        oldWidget.cacheVersion != widget.cacheVersion ||
        oldWidget.maxWidthDiskCache != widget.maxWidthDiskCache ||
        oldWidget.maxHeightDiskCache != widget.maxHeightDiskCache) {
      _updateCacheLookup();
    }
  }

  @override
  Widget build(BuildContext context) {
    final url = widget.imageUrl?.trim() ?? '';
    if (url.isEmpty) return _placeholder(context);
    final cacheKey = AppNetworkImage.cacheKeyFor(url, widget.cacheVersion);
    return FutureBuilder<bool>(
      future: _cacheLookup,
      builder: (context, snapshot) => _buildImage(
        url: url,
        cacheKey: cacheKey,
        cachedOnDisk: snapshot.data ?? false,
      ),
    );
  }

  Widget _buildImage({
    required String url,
    required String cacheKey,
    required bool cachedOnDisk,
  }) => CachedNetworkImage(
    key: ValueKey(cacheKey),
    imageUrl: url,
    cacheKey: cacheKey,
    cacheManager: AppImageCacheManager.instance,
    width: widget.width,
    height: widget.height,
    fit: widget.fit,
    alignment: widget.alignment,
    memCacheWidth: widget.memCacheWidth,
    memCacheHeight: widget.memCacheHeight,
    maxWidthDiskCache: widget.maxWidthDiskCache,
    maxHeightDiskCache: widget.maxHeightDiskCache,
    useOldImageOnUrlChange: true,
    // Keep a short transition for a genuinely new network response, while
    // disk-cache hits are restored without replaying an animation.
    fadeInDuration: cachedOnDisk ? Duration.zero : _networkFadeDuration,
    fadeOutDuration: cachedOnDisk ? Duration.zero : _networkFadeDuration,
    placeholderFadeInDuration: Duration.zero,
    placeholder: (context, _) => _placeholder(context),
    errorListener: (error) => _logError(url, error),
    errorWidget: (context, _, _) => _placeholder(context),
  );

  void _updateCacheLookup() {
    final url = widget.imageUrl?.trim() ?? '';
    if (url.isEmpty) {
      _cacheLookup = Future.value(false);
      return;
    }
    final cacheKey = AppNetworkImage.cacheKeyFor(url, widget.cacheVersion);
    _cacheLookup = AppImageCacheManager.instance
        .getFileFromCache(cacheKey)
        .then((file) => file != null);
  }

  Widget _placeholder(BuildContext context) =>
      widget.placeholderBuilder?.call(context) ??
      ColoredBox(
        color: context.colors.surfaceContainerHighest,
        child: Center(
          child: Icon(
            widget.fallbackIcon,
            color: context.colors.onSurfaceVariant,
          ),
        ),
      );

  void _logError(String url, Object error) {
    if (!kDebugMode) return;
    final status = error is HttpExceptionWithStatus
        ? error.statusCode.toString()
        : 'unknown';
    debugPrint(
      'image.load.failure '
      'url=$url status=$status '
      'errorType=${error.runtimeType} error=$error',
    );
  }
}
