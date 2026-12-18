import 'package:cloud_firestore/cloud_firestore.dart';

enum NotificationType { info, update, event, warning }

class AppNotification {
  final String id;
  final String title;
  final String message;
  final NotificationType type;
  final DateTime createdAt;
  final bool read;
  final String? imageUrl;
  final String? actionUrl;

  const AppNotification({
    required this.id,
    required this.title,
    required this.message,
    this.type = NotificationType.info,
    required this.createdAt,
    this.read = false,
    this.imageUrl,
    this.actionUrl,
  });

  factory AppNotification.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AppNotification(
      id: doc.id,
      title: data['title'] ?? '',
      message: data['message'] ?? '',
      type: _parseType(data['type']),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      read: data['read'] ?? false,
      imageUrl: data['imageUrl'],
      actionUrl: data['actionUrl'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'message': message,
      'type': type.name,
      'createdAt': FieldValue.serverTimestamp(),
      'read': read,
      'imageUrl': imageUrl,
      'actionUrl': actionUrl,
    };
  }

  static NotificationType _parseType(String? type) {
    switch (type) {
      case 'update':
        return NotificationType.update;
      case 'event':
        return NotificationType.event;
      case 'warning':
        return NotificationType.warning;
      default:
        return NotificationType.info;
    }
  }

  String get typeEmoji {
    switch (type) {
      case NotificationType.info:
        return 'ℹ️';
      case NotificationType.update:
        return '🔄';
      case NotificationType.event:
        return '🎉';
      case NotificationType.warning:
        return '⚠️';
    }
  }
}
