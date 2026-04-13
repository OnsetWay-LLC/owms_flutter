import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class QueuedOperation {
  final String id;
  final String method;
  final String path;
  final Map<String, dynamic>? body;
  final String createdAt;

  QueuedOperation({
    required this.id,
    required this.method,
    required this.path,
    this.body,
    String? createdAt,
  }) : createdAt = createdAt ?? DateTime.now().toIso8601String();

  Map<String, dynamic> toJson() => {
    'id': id,
    'method': method,
    'path': path,
    'body': body,
    'createdAt': createdAt,
  };

  factory QueuedOperation.fromJson(Map<String, dynamic> json) {
    return QueuedOperation(
      id: json['id'] as String,
      method: json['method'] as String,
      path: json['path'] as String,
      body: json['body'] as Map<String, dynamic>?,
      createdAt: json['createdAt'] as String,
    );
  }
}

class OperationQueue {
  static final OperationQueue _instance = OperationQueue._internal();
  factory OperationQueue() => _instance;
  OperationQueue._internal();

  static const String _storageKey = 'oms_operation_queue';
  List<QueuedOperation> _queue = [];
  bool _loaded = false;

  int get length => _queue.length;
  bool get isEmpty => _queue.isEmpty;
  bool get isNotEmpty => _queue.isNotEmpty;
  List<QueuedOperation> get operations => List.unmodifiable(_queue);

  Future<void> _ensureLoaded() async {
    if (_loaded) return;
    await _load();
    _loaded = true;
  }

  Future<void> enqueue(String method, String path, {Map<String, dynamic>? body}) async {
    await _ensureLoaded();
    final op = QueuedOperation(
      id: '${DateTime.now().millisecondsSinceEpoch}_${_queue.length}',
      method: method,
      path: path,
      body: body,
    );
    _queue.add(op);
    await _save();
    debugPrint('[Queue] Enqueued: $method $path (${_queue.length} pending)');
  }

  Future<List<QueuedOperation>> dequeueAll() async {
    await _ensureLoaded();
    final ops = List<QueuedOperation>.from(_queue);
    _queue.clear();
    await _save();
    debugPrint('[Queue] Dequeued all: ${ops.length} operations');
    return ops;
  }

  Future<void> clear() async {
    _queue.clear();
    await _save();
  }

  Future<void> _save() async {
    try {
      final json = jsonEncode(_queue.map((o) => o.toJson()).toList());
      if (kIsWeb) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_storageKey, json);
      } else {
        final file = File('${Directory.current.path}/.oms_cache/queue.json');
        final dir = file.parent;
        if (!await dir.exists()) await dir.create(recursive: true);
        await file.writeAsString(json);
      }
    } catch (e) {
      debugPrint('[Queue] Save error: $e');
    }
  }

  Future<void> _load() async {
    try {
      String? json;
      if (kIsWeb) {
        final prefs = await SharedPreferences.getInstance();
        json = prefs.getString(_storageKey);
      } else {
        final file = File('${Directory.current.path}/.oms_cache/queue.json');
        if (await file.exists()) {
          json = await file.readAsString();
        }
      }
      if (json != null && json.isNotEmpty) {
        final list = jsonDecode(json) as List;
        _queue = list.map((e) => QueuedOperation.fromJson(e as Map<String, dynamic>)).toList();
        debugPrint('[Queue] Loaded ${_queue.length} pending operations');
      }
    } catch (e) {
      debugPrint('[Queue] Load error: $e');
      _queue = [];
    }
  }
}
