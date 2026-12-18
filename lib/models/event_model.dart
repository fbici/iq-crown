import 'package:cloud_firestore/cloud_firestore.dart';

class EventModel {
  final String id;
  final String title;
  final String description;
  final String? image;
  final DateTime startDate;
  final DateTime endDate;
  final int bonusXp;
  final int bonusCoins;
  final bool enabled;
  final DateTime? updatedAt;

  const EventModel({
    required this.id,
    required this.title,
    required this.description,
    this.image,
    required this.startDate,
    required this.endDate,
    this.bonusXp = 0,
    this.bonusCoins = 0,
    this.enabled = true,
    this.updatedAt,
  });

  bool get isActive {
    final now = DateTime.now();
    return enabled && now.isAfter(startDate) && now.isBefore(endDate);
  }

  bool get isUpcoming {
    return enabled && DateTime.now().isBefore(startDate);
  }

  factory EventModel.fromMap(Map<String, dynamic> map) {
    return EventModel(
      id: map['id'] as String? ?? '',
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      image: map['image'] as String?,
      startDate: (map['startDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      endDate: (map['endDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      bonusXp: map['bonusXp'] as int? ?? 0,
      bonusCoins: map['bonusCoins'] as int? ?? 0,
      enabled: map['enabled'] as bool? ?? true,
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'image': image,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'bonusXp': bonusXp,
      'bonusCoins': bonusCoins,
      'enabled': enabled,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
