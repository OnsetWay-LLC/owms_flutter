import 'package:shared_preferences/shared_preferences.dart';

class AppConfig {
  static const String appName    = 'OnsetWay OMS';
  static const String appVersion = '1.0.0';

  static const String _kServerUrl = 'server_url';
  static const String _defaultUrl = 'http://localhost:8080';

  static const String _kMssqlHost = 'mssql_host';
  static const String _kMssqlPort = 'mssql_port';
  static const String _kMssqlUser = 'mssql_user';
  static const String _kMssqlPass = 'mssql_password';
  static const String _kMssqlDb   = 'mssql_database';
  static const String _kMssqlTrusted = 'mssql_trusted';

  static String _apiBaseUrl = '$_defaultUrl/api';

  static String get apiBaseUrl => _apiBaseUrl;

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_kServerUrl);
    if (saved != null && saved.isNotEmpty) {
      _apiBaseUrl = '${saved.trimRight()}/api';
    }
  }

  static Future<void> setServerUrl(String url) async {
    final clean = url.trimRight().replaceAll(RegExp(r'/$'), '');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kServerUrl, clean);
    _apiBaseUrl = '$clean/api';
  }

  static Future<String> getServerUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kServerUrl) ?? _defaultUrl;
  }

  static Future<bool> hasServerUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey(_kServerUrl);
  }

  static Future<void> clearServerUrl() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kServerUrl);
    _apiBaseUrl = '$_defaultUrl/api';
  }

  static Future<Map<String, String>> getSqlConfig() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'host':     prefs.getString(_kMssqlHost)    ?? r'localhost\SQLEXPRESS',
      'port':     prefs.getString(_kMssqlPort)    ?? '1433',
      'user':     prefs.getString(_kMssqlUser)    ?? 'sa',
      'password': prefs.getString(_kMssqlPass)    ?? '',
      'database': prefs.getString(_kMssqlDb)      ?? 'oms',
      'trusted':  prefs.getString(_kMssqlTrusted) ?? 'false',
    };
  }

  static Future<void> setSqlConfig({
    required String host,
    required String port,
    required String user,
    required String password,
    required String database,
    required bool trusted,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kMssqlHost, host);
    await prefs.setString(_kMssqlPort, port);
    await prefs.setString(_kMssqlUser, user);
    await prefs.setString(_kMssqlPass, password);
    await prefs.setString(_kMssqlDb, database);
    await prefs.setString(_kMssqlTrusted, trusted ? 'true' : 'false');
  }

  static Future<bool> hasSqlConfig() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey(_kMssqlHost);
  }
}
