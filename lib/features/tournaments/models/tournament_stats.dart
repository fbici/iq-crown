import 'package:cloud_firestore/cloud_firestore.dart';

/// Statistiques d'un joueur dans un tournoi.
class TournamentStats {
  final String userId;
  final String tournamentId;
  final int totalScore;
  final int gamesPlayed;
  final int gamesWon;
  final int correctAnswers;
  final int totalQuestions;
  final double accuracy;
  final double averageResponseTime;
  final int bestScore;
  final int currentStreak;
  final int bestStreak;
  final DateTime lastPlayedAt;

  const TournamentStats({
    required this.userId,
    required this.tournamentId,
    this.totalScore = 0,
    this.gamesPlayed = 0,
    this.gamesWon = 0,
    this.correctAnswers = 0,
    this.totalQuestions = 0,
    this.accuracy = 0.0,
    this.averageResponseTime = 0.0,
    this.bestScore = 0,
    this.currentStreak = 0,
    this.bestStreak = 0,
    required this.lastPlayedAt,
  });

  double get winRate => gamesPlayed > 0 ? (gamesWon / gamesPlayed) * 100 : 0.0;

  TournamentStats copyWith({
    String? userId,
    String? tournamentId,
    int? totalScore,
    int? gamesPlayed,
    int? gamesWon,
    int? correctAnswers,
    int? totalQuestions,
    double? accuracy,
    double? averageResponseTime,
    int? bestScore,
    int? currentStreak,
    int? bestStreak,
    DateTime? lastPlayedAt,
  }) {
    return TournamentStats(
      userId: userId ?? this.userId,
      tournamentId: tournamentId ?? this.tournamentId,
      totalScore: totalScore ?? this.totalScore,
      gamesPlayed: gamesPlayed ?? this.gamesPlayed,
      gamesWon: gamesWon ?? this.gamesWon,
      correctAnswers: correctAnswers ?? this.correctAnswers,
      totalQuestions: totalQuestions ?? this.totalQuestions,
      accuracy: accuracy ?? this.accuracy,
      averageResponseTime: averageResponseTime ?? this.averageResponseTime,
      bestScore: bestScore ?? this.bestScore,
      currentStreak: currentStreak ?? this.currentStreak,
      bestStreak: bestStreak ?? this.bestStreak,
      lastPlayedAt: lastPlayedAt ?? this.lastPlayedAt,
    );
  }

  factory TournamentStats.fromMap(Map<String, dynamic> map) {
    return TournamentStats(
      userId: map['userId'] as String,
      tournamentId: map['tournamentId'] as String,
      totalScore: map['totalScore'] as int? ?? 0,
      gamesPlayed: map['gamesPlayed'] as int? ?? 0,
      gamesWon: map['gamesWon'] as int? ?? 0,
      correctAnswers: map['correctAnswers'] as int? ?? 0,
      totalQuestions: map['totalQuestions'] as int? ?? 0,
      accuracy: (map['accuracy'] as num?)?.toDouble() ?? 0.0,
      averageResponseTime: (map['averageResponseTime'] as num?)?.toDouble() ?? 0.0,
      bestScore: map['bestScore'] as int? ?? 0,
      currentStreak: map['currentStreak'] as int? ?? 0,
      bestStreak: map['bestStreak'] as int? ?? 0,
      lastPlayedAt: _parseDate(map['lastPlayedAt']) ?? DateTime.now(),
    );
  }

  /// Tolère String ISO et Timestamp Firestore (serverTimestamp).
  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is String) return DateTime.tryParse(value);
    if (value is Timestamp) return value.toDate();
    return null;
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'tournamentId': tournamentId,
      'totalScore': totalScore,
      'gamesPlayed': gamesPlayed,
      'gamesWon': gamesWon,
      'correctAnswers': correctAnswers,
      'totalQuestions': totalQuestions,
      'accuracy': accuracy,
      'averageResponseTime': averageResponseTime,
      'bestScore': bestScore,
      'currentStreak': currentStreak,
      'bestStreak': bestStreak,
      'lastPlayedAt': lastPlayedAt.toIso8601String(),
    };
  }
}
