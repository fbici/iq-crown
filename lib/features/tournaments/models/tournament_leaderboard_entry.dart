/// Entrée du classement d'un tournoi.
class TournamentLeaderboardEntry {
  final int rank;
  final String userId;
  final String username;
  final int score;
  final int gamesPlayed;
  final double accuracy;
  final String? league;
  final String? avatarUrl;

  const TournamentLeaderboardEntry({
    required this.rank,
    required this.userId,
    required this.username,
    required this.score,
    this.gamesPlayed = 0,
    this.accuracy = 0.0,
    this.league,
    this.avatarUrl,
  });

  factory TournamentLeaderboardEntry.fromMap(Map<String, dynamic> map) {
    return TournamentLeaderboardEntry(
      rank: map['rank'] as int? ?? 0,
      userId: map['userId'] as String,
      username: map['username'] as String,
      score: map['score'] as int? ?? 0,
      gamesPlayed: map['gamesPlayed'] as int? ?? 0,
      accuracy: (map['accuracy'] as num?)?.toDouble() ?? 0.0,
      league: map['league'] as String?,
      avatarUrl: map['avatarUrl'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'rank': rank,
      'userId': userId,
      'username': username,
      'score': score,
      'gamesPlayed': gamesPlayed,
      'accuracy': accuracy,
      'league': league,
      'avatarUrl': avatarUrl,
    };
  }
}
