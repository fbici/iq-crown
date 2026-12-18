import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../core/services/crashlytics_service.dart';
import '../../models/app_notification.dart';

abstract class NotificationRepository {
  Future<List<AppNotification>> getNotifications(String userId);
  Stream<List<AppNotification>> watchNotifications(String userId);
  Future<void> markAsRead(String userId, String notificationId);
  Future<void> markAllAsRead(String userId);
  Future<int> getUnreadCount(String userId);
}

class FirestoreNotificationRepository implements NotificationRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference _userNotifications(String userId) =>
      _firestore.collection('users').doc(userId).collection('notifications');

  @override
  Future<List<AppNotification>> getNotifications(String userId) async {
    try {
      final snapshot = await _userNotifications(userId)
          .orderBy('createdAt', descending: true)
          .limit(50)
          .get();
      return snapshot.docs
          .map((doc) => AppNotification.fromFirestore(doc))
          .toList();
    } catch (e) {
      debugPrint('[NotificationRepo] Error getNotifications: $e');
      _logError('get_notifications', e.toString());
      return [];
    }
  }

  @override
  Stream<List<AppNotification>> watchNotifications(String userId) {
    return _userNotifications(userId)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => AppNotification.fromFirestore(doc))
            .toList())
        .handleError((e) {
      debugPrint('[NotificationRepo] Error watchNotifications: $e');
      return <AppNotification>[];
    });
  }

  @override
  Future<void> markAsRead(String userId, String notificationId) async {
    try {
      await _userNotifications(userId).doc(notificationId).update({'read': true});
    } catch (e) {
      debugPrint('[NotificationRepo] Error markAsRead: $e');
    }
  }

  @override
  Future<void> markAllAsRead(String userId) async {
    try {
      final batch = _firestore.batch();
      final snapshot = await _userNotifications(userId)
          .where('read', isEqualTo: false)
          .get();
      for (final doc in snapshot.docs) {
        batch.update(doc.reference, {'read': true});
      }
      await batch.commit();
    } catch (e) {
      debugPrint('[NotificationRepo] Error markAllAsRead: $e');
    }
  }

  @override
  Future<int> getUnreadCount(String userId) async {
    try {
      final snapshot = await _userNotifications(userId)
          .where('read', isEqualTo: false)
          .get();
      return snapshot.docs.length;
    } catch (e) {
      debugPrint('[NotificationRepo] Error getUnreadCount: $e');
      return 0;
    }
  }

  void _logError(String tag, String message) {
    try {
      CrashlyticsService().recordError(
        Exception('NotificationRepo/$tag: $message'),
        StackTrace.empty,
        reason: 'notification_repo_$tag',
      );
    } catch (_) {}
  }
}
