import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocalCacheService {
  static final LocalCacheService _instance = LocalCacheService._internal();
  factory LocalCacheService() => _instance;
  LocalCacheService._internal();

  static const String _cachePrefix = 'oms_cache_';
  static const String _lastSyncKey = 'oms_last_sync';
  String? _cacheDir;

  Future<String> get _cachePath async {
    if (_cacheDir != null) return _cacheDir!;
    if (kIsWeb) {
      _cacheDir = '';
      return _cacheDir!;
    }
    final dir = Directory('${Directory.current.path}/.oms_cache');
    if (!await dir.exists()) await dir.create(recursive: true);
    _cacheDir = dir.path;
    return _cacheDir!;
  }

  String _keyForPath(String apiPath) {
    return apiPath
        .replaceAll('/', '_')
        .replaceAll('?', '_')
        .replaceAll('&', '_')
        .replaceAll('=', '_');
  }

  Future<void> cacheResponse(String apiPath, dynamic data) async {
    try {
      final json = jsonEncode({
        'timestamp': DateTime.now().toIso8601String(),
        'data': data,
      });

      if (kIsWeb) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('$_cachePrefix${_keyForPath(apiPath)}', json);
      } else {
        final path = await _cachePath;
        final file = File('$path/${_keyForPath(apiPath)}.json');
        await file.writeAsString(json);
      }
    } catch (e) {
      debugPrint('Cache write error: $e');
    }
  }

  Future<dynamic> getCached(String apiPath) async {
    try {
      String? json;

      if (kIsWeb) {
        final prefs = await SharedPreferences.getInstance();
        json = prefs.getString('$_cachePrefix${_keyForPath(apiPath)}');
      } else {
        final path = await _cachePath;
        final file = File('$path/${_keyForPath(apiPath)}.json');
        if (await file.exists()) {
          json = await file.readAsString();
        }
      }

      if (json == null) return null;
      final decoded = jsonDecode(json);
      return decoded['data'];
    } catch (e) {
      debugPrint('Cache read error: $e');
      return null;
    }
  }

  Future<void> cacheSnapshot(Map<String, dynamic> snapshot) async {
    final data = snapshot['data'] as Map<String, dynamic>;
    for (final entry in data.entries) {
      await cacheResponse('/_snapshot_${entry.key}', entry.value);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastSyncKey, DateTime.now().toIso8601String());
  }

  Future<DateTime?> getLastSyncTime() async {
    final prefs = await SharedPreferences.getInstance();
    final ts = prefs.getString(_lastSyncKey);
    if (ts == null) return null;
    return DateTime.tryParse(ts);
  }

  Future<List<dynamic>?> getCachedTable(String tableName) async {
    final data = await getCached('/_snapshot_$tableName');
    if (data is List) return data;
    return null;
  }

  Future<void> clearAll() async {
    try {
      if (kIsWeb) {
        final prefs = await SharedPreferences.getInstance();
        final keys = prefs.getKeys().where((k) => k.startsWith(_cachePrefix));
        for (final k in keys) {
          await prefs.remove(k);
        }
      } else {
        final path = await _cachePath;
        final dir = Directory(path);
        if (await dir.exists()) {
          await dir.delete(recursive: true);
          await dir.create(recursive: true);
        }
      }
    } catch (e) {
      debugPrint('Cache clear error: $e');
    }
  }
}
