import 'dart:async';
import 'package:flutter/foundation.dart';
import 'api_service.dart';
import 'local_cache_service.dart';
import 'operation_queue.dart';
import 'connectivity_service.dart';

class DataService {
  static final DataService _instance = DataService._internal();
  factory DataService() => _instance;
  DataService._internal();

  final ApiService _api = ApiService();
  final LocalCacheService _cache = LocalCacheService();
  final OperationQueue _queue = OperationQueue();
  final ConnectivityService _connectivity = ConnectivityService();

  bool get isOnline => _connectivity.isOnline;
  bool get isOffline => _connectivity.isOffline;
  int get pendingOps => _queue.length;

  Future<void> initialize() async {
    _connectivity.startMonitoring();
    _connectivity.addListener(_onConnectivityChanged);
    await _connectivity.checkNow();
    if (_connectivity.isOnline && _queue.isNotEmpty) {
      await syncPendingOperations();
    }
  }

  void _onConnectivityChanged() {
    if (_connectivity.isOnline && _queue.isNotEmpty) {
      syncPendingOperations();
    }
  }

  Future<dynamic> get(String path, {bool forceCache = false}) async {
    if (forceCache || _connectivity.isOffline) {
      final cached = await _cache.getCached(path);
      if (cached != null) return cached;
      if (_connectivity.isOffline) {
        debugPrint('[DataService] OFFLINE — serving from cache: $path');
        return null;
      }
    }

    try {
      final data = await _api.get(path);
      if (data != null) {
        await _cache.cacheResponse(path, data);
      }
      return data;
    } catch (e) {
      debugPrint('[DataService] GET failed, trying cache: $e');
      return await _cache.getCached(path);
    }
  }

  Future<Map<String, dynamic>?> post(String path, Map<String, dynamic> body) async {
    if (_connectivity.isOffline) {
      await _queue.enqueue('POST', path, body: body);
      debugPrint('[DataService] OFFLINE — queued POST $path');
      return {'_queued': true, '_offlineId': '${DateTime.now().millisecondsSinceEpoch}'};
    }

    try {
      final data = await _api.post(path, body);
      return data;
    } catch (e) {
      await _queue.enqueue('POST', path, body: body);
      debugPrint('[DataService] POST failed, queued: $e');
      return {'_queued': true, '_offlineId': '${DateTime.now().millisecondsSinceEpoch}'};
    }
  }

  Future<Map<String, dynamic>?> patch(String path, Map<String, dynamic> body) async {
    if (_connectivity.isOffline) {
      await _queue.enqueue('PATCH', path, body: body);
      debugPrint('[DataService] OFFLINE — queued PATCH $path');
      return {'_queued': true};
    }

    try {
      final data = await _api.patch(path, body);
      return data;
    } catch (e) {
      await _queue.enqueue('PATCH', path, body: body);
      debugPrint('[DataService] PATCH failed, queued: $e');
      return {'_queued': true};
    }
  }

  Future<bool> delete(String path) async {
    if (_connectivity.isOffline) {
      await _queue.enqueue('DELETE', path);
      debugPrint('[DataService] OFFLINE — queued DELETE $path');
      return true;
    }

    try {
      await _api.delete(path);
      return true;
    } catch (e) {
      await _queue.enqueue('DELETE', path);
      debugPrint('[DataService] DELETE failed, queued: $e');
      return true;
    }
  }

  Future<SyncResult> syncPendingOperations() async {
    if (_queue.isEmpty) return SyncResult(0, 0, 0);

    final ops = await _queue.dequeueAll();
    debugPrint('[DataService] Syncing ${ops.length} queued operations...');

    try {
      final replayBody = ops.map((op) => op.toJson()).toList();
      final result = await _api.post('/sync/replay', {'operations': replayBody});

      final succeeded = result['succeeded'] as int? ?? 0;
      final failed = result['failed'] as int? ?? 0;

      debugPrint('[DataService] Sync complete: $succeeded ok, $failed failed');
      return SyncResult(ops.length, succeeded, failed);
    } catch (e) {
      debugPrint('[DataService] Sync replay failed: $e — re-queueing');
      for (final op in ops) {
        await _queue.enqueue(op.method, op.path, body: op.body);
      }
      return SyncResult(ops.length, 0, ops.length);
    }
  }

  Future<void> pullFullSnapshot() async {
    if (_connectivity.isOffline) return;

    try {
      final snapshot = await _api.get('/sync/snapshot');
      if (snapshot != null) {
        await _cache.cacheSnapshot(snapshot as Map<String, dynamic>);
        debugPrint('[DataService] Full snapshot cached');
      }
    } catch (e) {
      debugPrint('[DataService] Snapshot pull failed: $e');
    }
  }

  void dispose() {
    _connectivity.removeListener(_onConnectivityChanged);
  }
}

class SyncResult {
  final int total;
  final int succeeded;
  final int failed;
  SyncResult(this.total, this.succeeded, this.failed);
}
