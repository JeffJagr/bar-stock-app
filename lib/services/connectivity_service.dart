import 'dart:async';

enum ConnectivityStatus {
  online,
  offline,
}

class ConnectivityService {
  final StreamController<ConnectivityStatus> _controller =
      StreamController<ConnectivityStatus>.broadcast();

  ConnectivityStatus _latest = ConnectivityStatus.online;

  Stream<ConnectivityStatus> get statusStream => _controller.stream;
  ConnectivityStatus get latestStatus => _latest;

  void updateStatus(ConnectivityStatus status) {
    if (status == _latest) return;
    _latest = status;
    _controller.add(status);
  }

  void dispose() {
    _controller.close();
  }

  // TODO: Integrate connectivity_plus and update status automatically.
}
