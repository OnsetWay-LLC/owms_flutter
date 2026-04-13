import 'dart:async';
import 'package:flutter/foundation.dart';
import '../services/connectivity_service.dart';
import '../services/data_service.dart';
import '../services/operation_queue.dart';

class SyncProvider extends ChangeNotifier {
  final ConnectivityService _connectivity = ConnectivityService();
  final DataService _data = DataService();
  final OperationQueue _queue = OperationQueue();

  bool _isSyncing = false;
  String? _lastSyncMessage;
  Timer? _refreshTimer;

  bool get isOnline => _connectivity.isOnline;
  bool get isOffline => _connectivity.isOffline;
  bool get isSyncing => _isSyncing;
  int get pendingCount => _queue.length;
  String? get lastSyncMessage => _lastSyncMessage;

  SyncProvider() {
    _connectivity.addListener(_onConnectivityChanged);
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      notifyListeners();
    });
  }

  void _onConnectivityChanged() {
    if (_connectivity.isOnline && _queue.isNotEmpty) {
      syncNow();
    }
    notifyListeners();
  }

  Future<void> initialize() async {
    await _data.initialize();
    notifyListeners();
  }

  Future<void> syncNow() async {
    if (_isSyncing || _connectivity.isOffline) return;

    _isSyncing = true;
    _lastSyncMessage = 'جاري المزامنة...';
    notifyListeners();

    try {
      final result = await _data.syncPendingOperations();

      if (result.total > 0) {
        _lastSyncMessage = 'تمت مزامنة ${result.succeeded} من ${result.total} عملية';
        if (result.failed > 0) {
          _lastSyncMessage = '$_lastSyncMessage (${result.failed} فشل)';
        }
      }

      await _data.pullFullSnapshot();
      _lastSyncMessage = _lastSyncMessage ?? 'تمت المزامنة';
    } catch (e) {
      _lastSyncMessage = 'فشلت المزامنة: $e';
    }

    _isSyncing = false;
    notifyListeners();
  }

  Future<void> pullSnapshot() async {
    if (_connectivity.isOffline) return;
    _isSyncing = true;
    notifyListeners();

    await _data.pullFullSnapshot();

    _isSyncing = false;
    _lastSyncMessage = 'تم تحديث البيانات';
    notifyListeners();
  }

  @override
  void dispose() {
    _connectivity.removeListener(_onConnectivityChanged);
    _refreshTimer?.cancel();
    super.dispose();
  }
}
