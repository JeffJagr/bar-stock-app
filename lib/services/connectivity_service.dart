import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

enum ConnectivityStatus {
  online,
  offline,
}

class ConnectivityService {
  ConnectivityService({Connectivity? connectivity})
      : _connectivity = connectivity ?? Connectivity() {
    _init();
  }

  final Connectivity _connectivity;
  final StreamController<ConnectivityStatus> _controller =
      StreamController<ConnectivityStatus>.broadcast();
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  ConnectivityStatus _latest = ConnectivityStatus.online;

  Stream<ConnectivityStatus> get statusStream => _controller.stream;
  ConnectivityStatus get latestStatus => _latest;

  void updateStatus(ConnectivityStatus status) {
    if (status == _latest) return;
    _latest = status;
    _controller.add(status);
  }

  Future<void> _init() async {
    try {
      final initial = await _connectivity.checkConnectivity();
      updateStatus(_mapStatus(initial));
    } catch (_) {
      updateStatus(ConnectivityStatus.online);
    }

    _subscription = _connectivity.onConnectivityChanged.listen((results) {
      updateStatus(_mapStatus(results));
    });
  }

  ConnectivityStatus _mapStatus(List<ConnectivityResult> results) {
    if (results.isEmpty || results.contains(ConnectivityResult.none)) {
      return ConnectivityStatus.offline;
    }
    return ConnectivityStatus.online;
  }

  void dispose() {
    _subscription?.cancel();
    _controller.close();
  }
}
