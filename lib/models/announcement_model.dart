import 'package:cloud_firestore/cloud_firestore.dart';

class AnnouncementModel {
  final String id;
  final String title;
  final String message;
  final String? image;
  final int priority;
  final DateTime startDate;
  final DateTime endDate;
  final bool enabled;
  final DateTime? updatedAt;

  const AnnouncementModel({
    required this.id,
    required this.title,
    required this.message,
    this.image,
    this.priority = 0,
    required this.startDate,
    required this.endDate,
    this.enabled = true,
    this.updatedAt,
  });

  bool get isActive {
    final now = DateTime.now();
    return enabled && now.isAfter(startDate) && now.isBefore(endDate);
  }

  factory AnnouncementModel.fromMap(Map<String, dynamic> map) {
    return AnnouncementModel(
      id: map['id'] as String? ?? '',
      title: map['title'] as String? ?? '',
      message: map['message'] as String? ?? '',
      image: map['image'] as String?,
      priority: map['priority'] as int? ?? 0,
      startDate: (map['startDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      endDate: (map['endDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      enabled: map['enabled'] as bool? ?? true,
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'message': message,
      'image': image,
      'priority': priority,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'enabled': enabled,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
