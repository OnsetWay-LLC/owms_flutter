import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/models.dart';
import '../services/api_service.dart';

class NotificationProvider extends ChangeNotifier {
  final ApiService _api = ApiService();
  List<AppNotification> _notifications = [];
  int _unreadCount = 0;
  bool _isLoading = false;
  Timer? _pollTimer;

  List<AppNotification> get notifications => _notifications;
  int get unreadCount => _unreadCount;
  bool get isLoading => _isLoading;
  bool get hasUnread => _unreadCount > 0;

  void startPolling() {
    fetchNotifications();
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _fetchUnreadCount();
    });
  }

  void stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  Future<void> fetchNotifications() async {
    _isLoading = true;
    notifyListeners();
    try {
      final data = await _api.get('/notifications');
      if (data is List) {
        _notifications = data
            .map((e) => AppNotification.fromJson(e as Map<String, dynamic>))
            .toList();
        _unreadCount = _notifications.where((n) => !n.isRead).length;
      }
    } catch (_) {}
    _isLoading = false;
    notifyListeners();
  }

  Future<void> _fetchUnreadCount() async {
    try {
      final data = await _api.get('/notifications/unread-count');
      if (data is Map<String, dynamic>) {
        final newCount = (data['count'] as num?)?.toInt() ?? 0;
        if (newCount != _unreadCount) {
          _unreadCount = newCount;
          notifyListeners();
          if (newCount > 0) {
            fetchNotifications();
          }
        }
      }
    } catch (_) {}
  }

  Future<void> markAsRead(int notificationId) async {
    try {
      await _api.patch('/notifications/$notificationId/read', {});
      final idx = _notifications.indexWhere((n) => n.id == notificationId);
      if (idx >= 0 && !_notifications[idx].isRead) {
        _notifications[idx] = AppNotification(
          id: _notifications[idx].id,
          title: _notifications[idx].title,
          message: _notifications[idx].message,
          isRead: true,
          type: _notifications[idx].type,
          entityType: _notifications[idx].entityType,
          entityId: _notifications[idx].entityId,
          createdAt: _notifications[idx].createdAt,
        );
        _unreadCount = _notifications.where((n) => !n.isRead).length;
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> markAllAsRead() async {
    try {
      await _api.patch('/notifications/read-all', {});
      _notifications = _notifications.map((n) => AppNotification(
        id: n.id,
        title: n.title,
        message: n.message,
        isRead: true,
        type: n.type,
        entityType: n.entityType,
        entityId: n.entityId,
        createdAt: n.createdAt,
      )).toList();
      _unreadCount = 0;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> clearAll() async {
    try {
      await _api.delete('/notifications/clear-all');
      _notifications = [];
      _unreadCount = 0;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> dismissOne(int notificationId) async {
    try {
      await _api.delete('/notifications/$notificationId');
      _notifications.removeWhere((n) => n.id == notificationId);
      _unreadCount = _notifications.where((n) => !n.isRead).length;
      notifyListeners();
    } catch (_) {}
  }

  @override
  void dispose() {
    stopPolling();
    super.dispose();
  }
}
