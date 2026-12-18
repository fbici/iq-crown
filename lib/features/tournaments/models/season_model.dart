import 'package:cloud_firestore/cloud_firestore.dart';

/// État d'une saison.
enum SeasonState { upcoming, active, finished }

/// Modèle représentant une saison de tournois.
class SeasonModel {
  final String id;
  final String name;
  final String description;
  final DateTime startDate;
  final DateTime endDate;
  final SeasonState state;
  final int seasonNumber;
  final String? themeColor;
  final DateTime createdAt;
  final DateTime updatedAt;

  const SeasonModel({
    required this.id,
    required this.name,
    required this.description,
    required this.startDate,
    required this.endDate,
    this.state = SeasonState.upcoming,
    required this.seasonNumber,
    this.themeColor,
    required this.createdAt,
    required this.updatedAt,
  });

  Duration get timeRemaining {
    final now = DateTime.now();
    if (now.isAfter(endDate)) return Duration.zero;
    return endDate.difference(now);
  }

  double get progress {
    final total = endDate.difference(startDate).inSeconds;
    final elapsed = DateTime.now().difference(startDate).inSeconds;
    if (total <= 0) return 1.0;
    return (elapsed / total).clamp(0.0, 1.0);
  }

  bool get isActive {
    final now = DateTime.now();
    return now.isAfter(startDate) && now.isBefore(endDate);
  }

  SeasonModel copyWith({
    String? id,
    String? name,
    String? description,
    DateTime? startDate,
    DateTime? endDate,
    SeasonState? state,
    int? seasonNumber,
    String? themeColor,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SeasonModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      state: state ?? this.state,
      seasonNumber: seasonNumber ?? this.seasonNumber,
      themeColor: themeColor ?? this.themeColor,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Tolère String ISO et Timestamp Firestore (serverTimestamp).
  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is String) return DateTime.tryParse(value);
    if (value is Timestamp) return value.toDate();
    return null;
  }

  factory SeasonModel.fromMap(Map<String, dynamic> map) {
    return SeasonModel(
      id: map['id'] as String,
      name: map['name'] as String,
      description: map['description'] as String? ?? '',
      startDate: _parseDate(map['startDate']) ?? DateTime.now(),
      endDate: _parseDate(map['endDate']) ?? DateTime.now(),
      state: SeasonState.values.firstWhere(
        (e) => e.name == map['state'],
        orElse: () => SeasonState.upcoming,
      ),
      seasonNumber: map['seasonNumber'] as int,
      themeColor: map['themeColor'] as String?,
      createdAt: _parseDate(map['createdAt']) ?? DateTime.now(),
      updatedAt: _parseDate(map['updatedAt']) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate.toIso8601String(),
      'state': state.name,
      'seasonNumber': seasonNumber,
      'themeColor': themeColor,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}
