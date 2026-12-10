import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// The single persistent cache used by every network image in the app.
///
/// HTTP freshness still comes from the response headers. The stale period only
/// controls cleanup of files that have not been accessed for a long time.
abstract final class AppImageCacheManager {
  static const cacheKey = 'appNetworkImages';
  static const stalePeriod = Duration(days: 90);
  static const maxCacheObjects = 500;

  static final BaseCacheManager instance = _ConfiguredImageCacheManager();
}

/// Disk resizing in CachedNetworkImage requires the ImageCacheManager mixin.
/// A plain CacheManager triggers an assertion whenever maxWidth/maxHeight is
/// supplied and prevents every image from reaching the decode step in debug.
class _ConfiguredImageCacheManager extends CacheManager with ImageCacheManager {
  _ConfiguredImageCacheManager()
    : super(
        Config(
          AppImageCacheManager.cacheKey,
          stalePeriod: AppImageCacheManager.stalePeriod,
          maxNrOfCacheObjects: AppImageCacheManager.maxCacheObjects,
        ),
      );
}
