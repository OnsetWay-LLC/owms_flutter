import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;
  ApiException(this.statusCode, this.message);
  @override
  String toString() => 'ApiException($statusCode): $message';
}

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  String? _sessionCookie;
  final http.Client _client = http.Client();

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (_sessionCookie != null) 'Cookie': _sessionCookie!,
      };

  void _extractCookie(http.Response response) {
    final setCookie = response.headers['set-cookie'];
    if (setCookie != null) {
      final parts = setCookie.split(';').first.trim();
      if (parts.isNotEmpty) _sessionCookie = parts;
    }
  }

  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body) async {
    final uri = Uri.parse('${AppConfig.apiBaseUrl}$path');
    final response = await _client.post(uri, headers: _headers, body: jsonEncode(body));
    _extractCookie(response);
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode >= 400) {
      throw ApiException(response.statusCode, data['message'] ?? 'Request failed');
    }
    return data;
  }

  Future<dynamic> get(String path) async {
    final uri = Uri.parse('${AppConfig.apiBaseUrl}$path');
    final response = await _client.get(uri, headers: _headers);
    _extractCookie(response);
    if (response.statusCode == 304) return null;
    if (response.statusCode >= 400) {
      throw ApiException(response.statusCode, 'Request failed: ${response.statusCode}');
    }
    return jsonDecode(response.body);
  }

  Future<Map<String, dynamic>> patch(String path, Map<String, dynamic> body) async {
    final uri = Uri.parse('${AppConfig.apiBaseUrl}$path');
    final response = await _client.patch(uri, headers: _headers, body: jsonEncode(body));
    _extractCookie(response);
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode >= 400) {
      throw ApiException(response.statusCode, data['message'] ?? 'Request failed');
    }
    return data;
  }

  Future<void> delete(String path) async {
    final uri = Uri.parse('${AppConfig.apiBaseUrl}$path');
    final response = await _client.delete(uri, headers: _headers);
    if (response.statusCode >= 400) {
      throw ApiException(response.statusCode, 'Delete failed');
    }
  }

  void clearSession() => _sessionCookie = null;
}
