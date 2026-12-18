import 'package:flutter/material.dart';

enum League {
  bronze,
  silver,
  gold,
  platinum,
  diamond,
  legend;

  String get label {
    switch (this) {
      case League.bronze:
        return 'Bronze';
      case League.silver:
        return 'Argent';
      case League.gold:
        return 'Or';
      case League.platinum:
        return 'Platine';
      case League.diamond:
        return 'Diamant';
      case League.legend:
        return 'Légende';
    }
  }

  IconData get icon {
    switch (this) {
      case League.bronze:
        return Icons.shield;
      case League.silver:
        return Icons.shield;
      case League.gold:
        return Icons.emoji_events;
      case League.platinum:
        return Icons.diamond;
      case League.diamond:
        return Icons.diamond;
      case League.legend:
        return Icons.military_tech;
    }
  }

  Color get color {
    switch (this) {
      case League.bronze:
        return const Color(0xFFCD7F32);
      case League.silver:
        return const Color(0xFFC0C0C0);
      case League.gold:
        return const Color(0xFFFFD700);
      case League.platinum:
        return const Color(0xFFE5E4E2);
      case League.diamond:
        return const Color(0xFFB9F2FF);
      case League.legend:
        return const Color(0xFFFF6B6B);
    }
  }

  int get minXp {
    switch (this) {
      case League.bronze:
        return 0;
      case League.silver:
        return 500;
      case League.gold:
        return 2000;
      case League.platinum:
        return 5000;
      case League.diamond:
        return 10000;
      case League.legend:
        return 25000;
    }
  }

  int get nextXp {
    switch (this) {
      case League.bronze:
        return 500;
      case League.silver:
        return 2000;
      case League.gold:
        return 5000;
      case League.platinum:
        return 10000;
      case League.diamond:
        return 25000;
      case League.legend:
        return 25000;
    }
  }

  static League fromXp(int totalXp) {
    if (totalXp >= 25000) return League.legend;
    if (totalXp >= 10000) return League.diamond;
    if (totalXp >= 5000) return League.platinum;
    if (totalXp >= 2000) return League.gold;
    if (totalXp >= 500) return League.silver;
    return League.bronze;
  }
}

class UserModel {
  final String id;
  final String username;
  final String email;

  /// Statut géré par l'admin back-office: active | suspended | banned.
  /// Seul le back-office le modifie; le jeu l'applique au lancement.
  final String status;
  final int totalXp;
  final int coins;
  final int gamesPlayed;
  final int gamesWon;
  final int bestScore;
  final double averageAccuracy;
  final double averageResponseTime;
  final List<String> achievements;
  final DateTime createdAt;
  final DateTime lastActiveAt;

  /// Dernière écriture connue de ce profil (Firestore: dernière sync ou
  /// édition back-office). Null côté local tant qu'aucune synchro n'a eu lieu.
  final DateTime? updatedAt;

  const UserModel({
    required this.id,
    required this.username,
    this.email = '',
    this.status = 'active',
    this.totalXp = 0,
    this.coins = 0,
    this.gamesPlayed = 0,
    this.gamesWon = 0,
    this.bestScore = 0,
    this.averageAccuracy = 0,
    this.averageResponseTime = 0,
    this.achievements = const [],
    required this.createdAt,
    required this.lastActiveAt,
    this.updatedAt,
  });

  int get level => (totalXp / 200).floor() + 1;

  League get league => League.fromXp(totalXp);

  double get winRate =>
      gamesPlayed > 0 ? (gamesWon / gamesPlayed) * 100 : 0;

  UserModel copyWith({
    String? id,
    String? username,
    String? email,
    String? status,
    int? totalXp,
    int? coins,
    int? gamesPlayed,
    int? gamesWon,
    int? bestScore,
    double? averageAccuracy,
    double? averageResponseTime,
    List<String>? achievements,
    DateTime? createdAt,
    DateTime? lastActiveAt,
    DateTime? updatedAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      username: username ?? this.username,
      email: email ?? this.email,
      status: status ?? this.status,
      totalXp: totalXp ?? this.totalXp,
      coins: coins ?? this.coins,
      gamesPlayed: gamesPlayed ?? this.gamesPlayed,
      gamesWon: gamesWon ?? this.gamesWon,
      bestScore: bestScore ?? this.bestScore,
      averageAccuracy: averageAccuracy ?? this.averageAccuracy,
      averageResponseTime: averageResponseTime ?? this.averageResponseTime,
      achievements: achievements ?? this.achievements,
      createdAt: createdAt ?? this.createdAt,
      lastActiveAt: lastActiveAt ?? this.lastActiveAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] as String,
      username: map['username'] as String,
      email: map['email'] as String? ?? '',
      status: map['status'] as String? ?? 'active',
      totalXp: map['totalXp'] as int? ?? 0,
      coins: map['coins'] as int? ?? 0,
      gamesPlayed: map['gamesPlayed'] as int? ?? 0,
      gamesWon: map['gamesWon'] as int? ?? 0,
      bestScore: map['bestScore'] as int? ?? 0,
      averageAccuracy: (map['averageAccuracy'] as num?)?.toDouble() ?? 0,
      averageResponseTime:
          (map['averageResponseTime'] as num?)?.toDouble() ?? 0,
      achievements: List<String>.from(map['achievements'] ?? []),
      createdAt: DateTime.parse(map['createdAt'] as String),
      lastActiveAt: DateTime.parse(map['lastActiveAt'] as String),
      updatedAt: map['updatedAt'] == null
          ? null
          : DateTime.tryParse(map['updatedAt'].toString()),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'username': username,
      'email': email,
      'status': status,
      'totalXp': totalXp,
      'coins': coins,
      'gamesPlayed': gamesPlayed,
      'gamesWon': gamesWon,
      'bestScore': bestScore,
      'averageAccuracy': averageAccuracy,
      'averageResponseTime': averageResponseTime,
      'achievements': achievements,
      'createdAt': createdAt.toIso8601String(),
      'lastActiveAt': lastActiveAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }
}
