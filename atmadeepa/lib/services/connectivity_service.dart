import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

/// Connection states for the application.
enum ConnectionStatus { online, offline, checking }

/// A lightweight, robust connectivity monitor that checks real internet
/// reachability (via low-overhead DNS lookup) and notifies listeners immediately.
class ConnectivityService extends ChangeNotifier {
  ConnectivityService({
    Duration checkInterval = const Duration(seconds: 30),
    bool initialOnline = true,
    bool autoStart = false,
  }) : _isOnline = initialOnline {
    if (autoStart && !kIsWeb) {
      startMonitoring(interval: checkInterval);
    }
  }

  bool _isOnline = true;
  bool _isChecking = false;
  DateTime? _lastChecked;
  Timer? _timer;

  bool get isOnline => _isOnline;
  bool get isOffline => !_isOnline;
  bool get isChecking => _isChecking;
  DateTime? get lastChecked => _lastChecked;
  ConnectionStatus get status => _isChecking
      ? ConnectionStatus.checking
      : (_isOnline ? ConnectionStatus.online : ConnectionStatus.offline);

  /// Starts background periodic connectivity verification.
  void startMonitoring({Duration interval = const Duration(seconds: 30)}) {
    _timer?.cancel();
    _timer = Timer.periodic(interval, (_) => checkConnection());
  }

  /// Stops background periodic monitoring.
  void stopMonitoring() {
    _timer?.cancel();
    _timer = null;
  }

  /// Verifies real internet connectivity by looking up a reliable public host.
  Future<bool> checkConnection() async {
    if (_isChecking) return _isOnline;
    _isChecking = true;
    notifyListeners();

    bool online = false;
    try {
      if (kIsWeb) {
        online = true;
      } else {
        final result = await InternetAddress.lookup('google.com')
            .timeout(const Duration(seconds: 3));
        online = result.isNotEmpty && result[0].rawAddress.isNotEmpty;
      }
    } catch (_) {
      online = false;
    }

    _isChecking = false;
    _lastChecked = DateTime.now();
    if (_isOnline != online) {
      _isOnline = online;
    }
    notifyListeners();
    return _isOnline;
  }

  /// Manually mark as offline (e.g. when network calls fail with SocketException or Timeout)
  void setOffline() {
    if (_isOnline) {
      _isOnline = false;
      _lastChecked = DateTime.now();
      notifyListeners();
    }
  }

  /// Manually mark as online (e.g. when a cloud sync or network operation succeeds)
  void setOnline() {
    if (!_isOnline) {
      _isOnline = true;
      _lastChecked = DateTime.now();
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }
}
