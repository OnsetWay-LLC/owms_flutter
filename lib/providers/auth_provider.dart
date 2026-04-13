import 'package:flutter/foundation.dart';
import '../models/models.dart';
import '../services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  User? _user;
  bool _isLoading = true;
  String? _error;

  User? get user => _user;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _user != null;

  final ApiService _api = ApiService();

  AuthProvider() {
    _init();
  }

  Future<void> _init() async {
    try {
      final data = await _api.get('/auth/me');
      if (data != null) {
        _user = User.fromJson(data as Map<String, dynamic>);
      }
    } catch (_) {
      _user = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> login(String username, String password) async {
    _error = null;
    _isLoading = true;
    notifyListeners();
    try {
      final data = await _api.post('/auth/login', {
        'username': username,
        'password': password,
      });
      final userData = data.containsKey('user') ? data['user'] as Map<String, dynamic> : data;
      _user = User.fromJson(userData);
      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'Connection failed. Check your network.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    try {
      await _api.post('/auth/logout', {});
    } catch (_) {}
    _api.clearSession();
    _user = null;
    notifyListeners();
  }

  Future<bool> changePassword(String current, String newPwd) async {
    try {
      await _api.patch('/auth/change-password', {
        'currentPassword': current,
        'newPassword': newPwd,
      });
      return true;
    } catch (_) {
      return false;
    }
  }
}
