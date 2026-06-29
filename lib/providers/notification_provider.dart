import 'package:flutter/material.dart';
import '../models/notification_model.dart';
import '../services/notification_service.dart';

class NotificationProvider extends ChangeNotifier {
  final NotificationService _service = NotificationService();

  Stream<List<NotificationModel>> getRecentNotificationsStream({int limit = 5}) =>
      _service.getRecentNotifications(limit: limit);

  Stream<int> getUnreadCountStream() => _service.getUnreadCount();

  Future<void> markAsRead(String id) async {
    try {
      await _service.markAsRead(id);
    } catch (e) {
      debugPrint('Error marking notification as read: $e');
    }
  }
}
