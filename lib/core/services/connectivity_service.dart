import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get/get.dart';

/// Abstraction for reactive network connectivity monitoring.
abstract class ConnectivityService {
  RxBool get isOnline;
  RxBool get isSimulatedOffline;
  Stream<bool> get onConnectivityChanged;

  Future<void> initialize();
  Future<bool> checkConnectivity();
  void setSimulatedOffline(bool value);
  void dispose();
}

/// Implementation of [ConnectivityService] backed by `connectivity_plus`.
class DeviceConnectivityService implements ConnectivityService {
  DeviceConnectivityService({
    Connectivity? connectivity,
    Future<bool> Function()? reachabilityProbe,
  }) : _connectivity = connectivity ?? Connectivity(),
       _reachabilityProbe = reachabilityProbe ?? _defaultReachabilityProbe;

  final Connectivity _connectivity;
  final Future<bool> Function() _reachabilityProbe;

  @override
  final RxBool isOnline = true.obs;

  @override
  final RxBool isSimulatedOffline = false.obs;

  final StreamController<bool> _statusController =
      StreamController<bool>.broadcast();
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  bool _hasConnectedInterface = true;

  @override
  Stream<bool> get onConnectivityChanged => _statusController.stream;

  @override
  Future<void> initialize() async {
    await checkConnectivity();
    _subscription = _connectivity.onConnectivityChanged.listen(
      _handleConnectivityResults,
    );
  }

  @override
  Future<bool> checkConnectivity() async {
    try {
      final results = await _connectivity.checkConnectivity();
      return _handleConnectivityResults(results);
    } catch (_) {
      _updateStatus(false);
      return false;
    }
  }

  @override
  void setSimulatedOffline(bool value) {
    isSimulatedOffline.value = value;
    if (value) {
      _updateStatus(false);
    } else {
      unawaited(checkConnectivity());
    }
  }

  Future<bool> _handleConnectivityResults(
    List<ConnectivityResult> results,
  ) async {
    final hasInterface = results.any(
      (result) => result != ConnectivityResult.none,
    );
    _hasConnectedInterface = hasInterface;

    if (isSimulatedOffline.value || !hasInterface) {
      _updateStatus(false);
      return false;
    }

    // Even when a network interface exists, verify basic reachability.
    final reachable = await _reachabilityProbe();
    _updateStatus(reachable);
    return reachable;
  }

  void _updateStatus(bool online) {
    final effectiveOnline =
        online && !isSimulatedOffline.value && _hasConnectedInterface;
    final previous = isOnline.value;
    isOnline.value = effectiveOnline;
    if (previous != effectiveOnline) {
      _statusController.add(effectiveOnline);
    }
  }

  static Future<bool> _defaultReachabilityProbe() async {
    try {
      final result = await InternetAddress.lookup(
        'example.com',
      ).timeout(const Duration(seconds: 3));
      return result.isNotEmpty && result.first.rawAddress.isNotEmpty;
    } on SocketException {
      return false;
    } on TimeoutException {
      return false;
    } catch (_) {
      // Fall back to assuming online if platform DNS lookup is restricted.
      return true;
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _statusController.close();
  }
}
