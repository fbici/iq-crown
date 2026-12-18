import 'package:cloud_firestore/cloud_firestore.dart';

/// Modèle représentant un participant à un tournoi.
class TournamentParticipant {
  final String id;
  final String userId;
  final String username;
  final String tournamentId;
  final int score;
  final int gamesPlayed;
  final int correctAnswers;
  final int totalQuestions;
  final double accuracy;
  final DateTime joinedAt;
  final DateTime lastPlayedAt;
  final int? rank;
  final String? league;

  const TournamentParticipant({
    required this.id,
    required this.userId,
    required this.username,
    required this.tournamentId,
    this.score = 0,
    this.gamesPlayed = 0,
    this.correctAnswers = 0,
    this.totalQuestions = 0,
    this.accuracy = 0.0,
    required this.joinedAt,
    required this.lastPlayedAt,
    this.rank,
    this.league,
  });

  TournamentParticipant copyWith({
    String? id,
    String? userId,
    String? username,
    String? tournamentId,
    int? score,
    int? gamesPlayed,
    int? correctAnswers,
    int? totalQuestions,
    double? accuracy,
    DateTime? joinedAt,
    DateTime? lastPlayedAt,
    int? rank,
    String? league,
  }) {
    return TournamentParticipant(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      username: username ?? this.username,
      tournamentId: tournamentId ?? this.tournamentId,
      score: score ?? this.score,
      gamesPlayed: gamesPlayed ?? this.gamesPlayed,
      correctAnswers: correctAnswers ?? this.correctAnswers,
      totalQuestions: totalQuestions ?? this.totalQuestions,
      accuracy: accuracy ?? this.accuracy,
      joinedAt: joinedAt ?? this.joinedAt,
      lastPlayedAt: lastPlayedAt ?? this.lastPlayedAt,
      rank: rank ?? this.rank,
      league: league ?? this.league,
    );
  }

  factory TournamentParticipant.fromMap(Map<String, dynamic> map) {
    return TournamentParticipant(
      id: map['id'] as String,
      userId: map['userId'] as String,
      username: map['username'] as String,
      tournamentId: map['tournamentId'] as String,
      score: map['score'] as int? ?? 0,
      gamesPlayed: map['gamesPlayed'] as int? ?? 0,
      correctAnswers: map['correctAnswers'] as int? ?? 0,
      totalQuestions: map['totalQuestions'] as int? ?? 0,
      accuracy: (map['accuracy'] as num?)?.toDouble() ?? 0.0,
      joinedAt: _parseDate(map['joinedAt']) ?? DateTime.now(),
      lastPlayedAt: _parseDate(map['lastPlayedAt']) ?? DateTime.now(),
      rank: map['rank'] as int?,
      league: map['league'] as String?,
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
      'id': id,
      'userId': userId,
      'username': username,
      'tournamentId': tournamentId,
      'score': score,
      'gamesPlayed': gamesPlayed,
      'correctAnswers': correctAnswers,
      'totalQuestions': totalQuestions,
      'accuracy': accuracy,
      'joinedAt': joinedAt.toIso8601String(),
      'lastPlayedAt': lastPlayedAt.toIso8601String(),
      'rank': rank,
      'league': league,
    };
  }
}
