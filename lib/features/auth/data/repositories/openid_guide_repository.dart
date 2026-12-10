import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../app/providers/core_providers.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/network/auth_interceptor.dart';
import '../../../../core/network/interceptors/user_sign_interceptor.dart';

final openIdGuideRepositoryProvider = Provider<OpenIdGuideRepository>((ref) {
  return OpenIdGuideRepository(ref.watch(dioClientProvider).dio);
});

class OpenIdGuide {
  const OpenIdGuide(this.markdown, {this.showingSavedCopy = false});

  final String markdown;
  final bool showingSavedCopy;
}

class OpenIdGuideRepository {
  OpenIdGuideRepository(this._dio, {SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static final source = Uri.parse(AppConfig.openIdGuideUrl);
  static final _cacheKey = 'openidGuide.v1.$source';
  static const _freshFor = Duration(hours: 1);
  static const _maxLength = 200000;

  final Dio _dio;
  final SharedPreferencesAsync _preferences;

  Future<OpenIdGuide> load({
    bool force = false,
    CancelToken? cancelToken,
  }) async {
    final saved = await _readSaved();
    final age = saved == null
        ? null
        : DateTime.now().difference(saved.checkedAt);
    if (!force && age != null && !age.isNegative && age < _freshFor) {
      return OpenIdGuide(saved!.markdown);
    }
    try {
      final response = await _dio.getUri<String>(
        source,
        cancelToken: cancelToken,
        options: Options(
          responseType: ResponseType.plain,
          receiveTimeout: const Duration(seconds: 12),
          followRedirects: false,
          headers: {'Accept': 'text/markdown, text/plain'},
          extra: {
            AuthInterceptor.requiresAuthKey: false,
            UserSignInterceptor.omitUserSignKey: true,
          },
        ),
      );
      final markdown = response.data?.trim();
      if (markdown == null ||
          markdown.isEmpty ||
          markdown.length > _maxLength ||
          (response.headers
                  .value(Headers.contentTypeHeader)
                  ?.contains('text/html') ??
              false)) {
        throw const FormatException('无效的教程内容');
      }
      await _save(markdown);
      return OpenIdGuide(markdown);
    } on DioException catch (error) {
      if (error.type == DioExceptionType.cancel || saved == null) rethrow;
      return OpenIdGuide(saved.markdown, showingSavedCopy: true);
    } on FormatException {
      if (saved == null) rethrow;
      return OpenIdGuide(saved.markdown, showingSavedCopy: true);
    }
  }

  Future<({String markdown, DateTime checkedAt})?> _readSaved() async {
    try {
      final raw = await _preferences.getString(_cacheKey);
      if (raw == null) return null;
      final record = jsonDecode(raw);
      if (record
          case {
            'markdown': final String markdown,
            'checkedAt': final int checkedAt,
          }
          when markdown.isNotEmpty && markdown.length <= _maxLength) {
        return (
          markdown: markdown,
          checkedAt: DateTime.fromMillisecondsSinceEpoch(checkedAt),
        );
      }
    } on FormatException {
      return null;
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
    return null;
  }

  Future<void> _save(String markdown) async {
    try {
      await _preferences.setString(
        _cacheKey,
        jsonEncode({
          'markdown': markdown,
          'checkedAt': DateTime.now().millisecondsSinceEpoch,
        }),
      );
    } on PlatformException {
      // Storage can be unavailable while the fetched document is still usable.
    } on MissingPluginException {
      // The document remains usable for this visit.
    }
  }
}
