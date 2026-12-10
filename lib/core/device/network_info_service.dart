import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

abstract interface class NetworkInfoProvider {
  Future<String> getNetType();

  void dispose();
}

class NetworkInfoService implements NetworkInfoProvider {
  NetworkInfoService({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity() {
    _subscription = _connectivity.onConnectivityChanged.listen(
      _update,
      onError: (_) => _netType = 'OFFLINE',
    );
    unawaited(_initialize());
  }

  final Connectivity _connectivity;
  late final StreamSubscription<List<ConnectivityResult>> _subscription;
  String _netType = 'OFFLINE';

  @override
  Future<String> getNetType() async => _netType;

  Future<void> _initialize() async {
    try {
      _update(await _connectivity.checkConnectivity());
    } catch (_) {
      _netType = 'OFFLINE';
    }
  }

  void _update(List<ConnectivityResult> results) {
    _netType = _mapResults(results);
  }

  String _mapResults(List<ConnectivityResult> results) {
    if (results.contains(ConnectivityResult.wifi)) return 'WIFI';
    if (results.contains(ConnectivityResult.ethernet)) return 'ETHERNET';
    if (results.contains(ConnectivityResult.mobile)) return 'MOBILE';
    if (results.contains(ConnectivityResult.vpn)) return 'VPN';
    if (results.contains(ConnectivityResult.bluetooth)) return 'BLUETOOTH';
    if (results.contains(ConnectivityResult.other)) return 'OTHER';
    return 'OFFLINE';
  }

  @override
  void dispose() {
    unawaited(_subscription.cancel());
  }
}
