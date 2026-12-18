import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../models/user_model.dart';
import '../../core/services/crashlytics_service.dart';

enum LeaderboardTab { xp, level, coins, bestScore }

class LeaderboardEntry {
  final String uid;
  final String username;
  final int level;
  final String league;
  final int totalXp;
  final int coins;
  final int bestScore;
  final int gamesPlayed;
  final DateTime updatedAt;

  const LeaderboardEntry({
    required this.uid,
    required this.username,
    required this.level,
    required this.league,
    required this.totalXp,
    required this.coins,
    required this.bestScore,
    required this.gamesPlayed,
    required this.updatedAt,
  });

  factory LeaderboardEntry.fromFirestore(Map<String, dynamic> data) {
    return LeaderboardEntry(
      uid: data['uid'] as String? ?? '',
      username: data['username'] as String? ?? 'Joueur',
      level: data['level'] as int? ?? 1,
      league: data['league'] as String? ?? 'bronze',
      totalXp: data['totalXp'] as int? ?? 0,
      coins: data['coins'] as int? ?? 0,
      bestScore: data['bestScore'] as int? ?? 0,
      gamesPlayed: data['gamesPlayed'] as int? ?? 0,
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  int getValueForTab(LeaderboardTab tab) {
    switch (tab) {
      case LeaderboardTab.xp:
        return totalXp;
      case LeaderboardTab.level:
        return level;
      case LeaderboardTab.coins:
        return coins;
      case LeaderboardTab.bestScore:
        return bestScore;
    }
  }
}

abstract class LeaderboardRepository {
  Future<List<LeaderboardEntry>> loadTopPlayers(LeaderboardTab tab, {int limit = 100});
  Future<void> updateLeaderboardEntry(UserModel user);
  Future<int> getUserRank(String uid, LeaderboardTab tab);
  Future<void> deleteEntry(String uid);
}

class FirestoreLeaderboardRepository implements LeaderboardRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference get _leaderboardCollection =>
      _firestore.collection('leaderboards').doc('global').collection('users');

  String _getFieldName(LeaderboardTab tab) {
    switch (tab) {
      case LeaderboardTab.xp:
        return 'totalXp';
      case LeaderboardTab.level:
        return 'level';
      case LeaderboardTab.coins:
        return 'coins';
      case LeaderboardTab.bestScore:
        return 'bestScore';
    }
  }

  @override
  Future<List<LeaderboardEntry>> loadTopPlayers(LeaderboardTab tab, {int limit = 100}) async {
    try {
      final fieldName = _getFieldName(tab);
      final snapshot = await _leaderboardCollection
          .orderBy(fieldName, descending: true)
          .limit(limit)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return LeaderboardEntry.fromFirestore(data);
      }).toList();
    } catch (e) {
      debugPrint('[LeaderboardRepo] Erreur loadTopPlayers: $e');
      return [];
    }
  }

  @override
  Future<void> updateLeaderboardEntry(UserModel user) async {
    try {
      final data = {
        'uid': user.id,
        'username': user.username,
        'level': user.level,
        'league': user.league.name,
        'totalXp': user.totalXp,
        'coins': user.coins,
        'bestScore': user.bestScore,
        'gamesPlayed': user.gamesPlayed,
        'gamesWon': user.gamesWon,
        'averageAccuracy': user.averageAccuracy,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      await _leaderboardCollection.doc(user.id).set(data, SetOptions(merge: true));
    } catch (e) {
      debugPrint('[LeaderboardRepo] Erreur updateLeaderboardEntry: $e');
    }
  }

  /// Supprime l'entrée du joueur du classement (suppression de
  /// compte — mode intérimaire, sans Cloud Function).
  @override
  Future<void> deleteEntry(String uid) async {
    try {
      await _leaderboardCollection.doc(uid).delete();
    } catch (e) {
      debugPrint('[LeaderboardRepo] Erreur deleteEntry: $e');
    }
  }

  @override
  Future<int> getUserRank(String uid, LeaderboardTab tab) async {
    try {
      final fieldName = _getFieldName(tab);
      final userDoc = await _leaderboardCollection.doc(uid).get();
      if (!userDoc.exists) return -1;

      final userData = userDoc.data() as Map<String, dynamic>;
      final userValue = userData[fieldName] as int? ?? 0;

      final countSnapshot = await _leaderboardCollection
          .where(fieldName, isGreaterThan: userValue)
          .count()
          .get();

      return (countSnapshot.count ?? 0) + 1;
    } catch (e) {
      debugPrint('[LeaderboardRepo] Erreur getUserRank: $e');
      return -1;
    }
  }
}
