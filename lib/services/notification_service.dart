import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/notification_model.dart';

class NotificationService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final String _collection = 'notifications';

  Stream<List<NotificationModel>> getRecentNotifications({int limit = 5}) {
    return _db
        .collection(_collection)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => NotificationModel.fromFirestore(doc))
            .toList());
  }

  Stream<int> getUnreadCount() {
    return _db
        .collection(_collection)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  Future<void> markAsRead(String notificationId) async {
    await _db.collection(_collection).doc(notificationId).update({'isRead': true});
  }

  Future<void> logNotification({
    required String title,
    required String message,
    required String type,
  }) async {
    final notification = NotificationModel(
      id: '',
      title: title,
      message: message,
      type: type,
      createdAt: DateTime.now(),
      isRead: false,
    );
    await _db.collection(_collection).add(notification.toMap());
  }
}
