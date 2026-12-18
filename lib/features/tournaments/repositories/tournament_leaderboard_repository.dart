import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/tournament_leaderboard_entry.dart';
import '../models/tournament_participant.dart';

/// Repository pour le classement des tournois dans Firestore.
class TournamentLeaderboardRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference get _participantsCollection =>
      _firestore.collection('tournament_participants');
  CollectionReference get _leaderboardCollection =>
      _firestore.collection('tournament_leaderboards');

  /// Récupère le classement d'un tournoi.
  Future<List<TournamentLeaderboardEntry>> getLeaderboard(
    String tournamentId, {
    int limit = 100,
  }) async {
    try {
      final snapshot = await _participantsCollection
          .where('tournamentId', isEqualTo: tournamentId)
          .orderBy('score', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs.asMap().entries.map((entry) {
        final data = entry.value.data() as Map<String, dynamic>;
        return TournamentLeaderboardEntry(
          rank: entry.key + 1,
          userId: data['userId'] as String,
          username: data['username'] as String,
          score: data['score'] as int? ?? 0,
          gamesPlayed: data['gamesPlayed'] as int? ?? 0,
          accuracy: (data['accuracy'] as num?)?.toDouble() ?? 0.0,
          league: data['league'] as String?,
        );
      }).toList();
    } catch (e) {
      debugPrint('[TournamentLeaderboard] Erreur getLeaderboard: $e');
      return [];
    }
  }

  /// Stream du classement en temps réel.
  Stream<List<TournamentLeaderboardEntry>> watchLeaderboard(
    String tournamentId, {
    int limit = 100,
  }) {
    return _participantsCollection
        .where('tournamentId', isEqualTo: tournamentId)
        .orderBy('score', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.asMap().entries.map((entry) {
        final data = entry.value.data() as Map<String, dynamic>;
        return TournamentLeaderboardEntry(
          rank: entry.key + 1,
          userId: data['userId'] as String,
          username: data['username'] as String,
          score: data['score'] as int? ?? 0,
          gamesPlayed: data['gamesPlayed'] as int? ?? 0,
          accuracy: (data['accuracy'] as num?)?.toDouble() ?? 0.0,
          league: data['league'] as String?,
        );
      }).toList();
    });
  }

  /// Ajoute ou met à jour un participant.
  Future<void> upsertParticipant(TournamentParticipant participant) async {
    try {
      final data = participant.toMap();
      data['updatedAt'] = FieldValue.serverTimestamp();
      await _participantsCollection
          .doc('${participant.tournamentId}_${participant.userId}')
          .set(data, SetOptions(merge: true));
    } catch (e) {
      debugPrint('[TournamentLeaderboard] Erreur upsertParticipant: $e');
    }
  }

  /// Récupère le rang d'un joueur dans un tournoi.
  Future<int?> getPlayerRank(String tournamentId, String userId) async {
    try {
      final snapshot = await _participantsCollection
          .where('tournamentId', isEqualTo: tournamentId)
          .orderBy('score', descending: true)
          .get();

      for (var i = 0; i < snapshot.docs.length; i++) {
        final data = snapshot.docs[i].data() as Map<String, dynamic>;
        if (data['userId'] == userId) {
          return i + 1;
        }
      }
      return null;
    } catch (e) {
      debugPrint('[TournamentLeaderboard] Erreur getPlayerRank: $e');
      return null;
    }
  }

  /// Récupère les statistiques d'un joueur dans un tournoi.
  Future<Map<String, dynamic>?> getPlayerStats(
    String tournamentId,
    String userId,
  ) async {
    try {
      final doc = await _participantsCollection
          .doc('${tournamentId}_$userId')
          .get();
      if (doc.exists && doc.data() != null) {
        return doc.data() as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      debugPrint('[TournamentLeaderboard] Erreur getPlayerStats: $e');
      return null;
    }
  }
}
