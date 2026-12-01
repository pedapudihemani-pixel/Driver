import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

abstract class ConnectivityService {
  Stream<bool> get onConnectivityChanged;
  bool get isOnline;

  Future<void> initialize();
  Future<void> dispose();
}

class AppConnectivityService implements ConnectivityService {
  AppConnectivityService({Connectivity? connectivity})
      : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;
  final StreamController<bool> _controller = StreamController<bool>.broadcast();

  StreamSubscription<List<ConnectivityResult>>? _subscription;
  bool _isOnline = true;
  bool? _lastEmittedState;

  @override
  Stream<bool> get onConnectivityChanged => _controller.stream;

  @override
  bool get isOnline => _isOnline;

  @override
  Future<void> initialize() async {
    try {
      final results = await _connectivity.checkConnectivity();
      _isOnline = _hasConnection(results);
    } catch (_) {
      _isOnline = true;
    }

    _emitIfChanged();

    try {
      _subscription = _connectivity.onConnectivityChanged.listen((results) {
        _isOnline = _hasConnection(results);
        _emitIfChanged();
      });
    } catch (_) {
      // Platform stream may not be available in unit test environments.
    }
  }

  bool _hasConnection(List<ConnectivityResult> results) {
    return results.any((result) => result != ConnectivityResult.none);
  }

  void _emitIfChanged() {
    if (_controller.isClosed) return;
    if (_lastEmittedState != _isOnline) {
      _lastEmittedState = _isOnline;
      _controller.add(_isOnline);
    }
  }

  @override
  Future<void> dispose() async {
    await _subscription?.cancel();
    await _controller.close();
  }
}
