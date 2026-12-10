import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/network/dio_client.dart';
import '../../core/network/inspector/network_inspector_store.dart';
import '../../core/network/inspector/network_har_archive.dart';
import '../../core/storage/token_storage.dart';

part 'core_providers.g.dart';

@Riverpod(keepAlive: true)
TokenStorage tokenStorage(Ref ref) =>
    const TokenStorage(FlutterSecureStorage());

@Riverpod(keepAlive: true)
Future<SharedPreferences> sharedPreferences(Ref ref) =>
    SharedPreferences.getInstance();

@Riverpod(keepAlive: true)
NetworkInspectorStore networkInspectorStore(Ref ref) {
  final archive = kDebugMode && defaultTargetPlatform == TargetPlatform.android
      ? NetworkHarArchive()
      : null;
  final store = NetworkInspectorStore(
    maxPayloadBytes: archive == null ? 64 * 1024 : null,
    onRecord: archive?.record,
  );
  ref.onDispose(store.dispose);
  return store;
}

@Riverpod(keepAlive: true)
DioClient dioClient(Ref ref) {
  final client = DioClient(
    ref.watch(tokenStorageProvider),
    networkInspectorStore: ref.watch(networkInspectorStoreProvider),
  );
  ref.onDispose(client.close);
  return client;
}
