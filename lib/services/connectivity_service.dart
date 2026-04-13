import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';

class ConnectivityService extends ChangeNotifier {
  static final ConnectivityService _instance = ConnectivityService._internal();
  factory ConnectivityService() => _instance;
  ConnectivityService._internal();

  bool _isOnline = false;
  bool _checking = false;
  Timer? _timer;
  DateTime? _lastCheck;

  bool get isOnline => _isOnline;
  bool get isOffline => !_isOnline;
  bool get isChecking => _checking;
  DateTime? get lastCheck => _lastCheck;

  void startMonitoring({Duration interval = const Duration(seconds: 10)}) {
    _timer?.cancel();
    checkNow();
    _timer = Timer.periodic(interval, (_) => checkNow());
  }

  void stopMonitoring() {
    _timer?.cancel();
    _timer = null;
  }

  Future<bool> checkNow() async {
    if (_checking) return _isOnline;
    _checking = true;

    final wasOnline = _isOnline;
    try {
      final url = Uri.parse('${AppConfig.apiBaseUrl}/health');
      final response = await http.get(url).timeout(const Duration(seconds: 5));
      _isOnline = response.statusCode == 200;
    } catch (_) {
      _isOnline = false;
    }

    _checking = false;
    _lastCheck = DateTime.now();

    if (wasOnline != _isOnline) {
      debugPrint('[Connectivity] Status changed: ${_isOnline ? "ONLINE" : "OFFLINE"}');
      notifyListeners();
    }

    return _isOnline;
  }

  @override
  void dispose() {
    stopMonitoring();
    super.dispose();
  }
}
