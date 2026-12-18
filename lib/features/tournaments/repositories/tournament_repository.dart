import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/tournament_model.dart';

/// Repository pour la gestion des tournois dans Firestore.
/// Lit les champs du panel admin (status, gameMode, etc.)
class TournamentRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference get _tournamentsCollection =>
      _firestore.collection('tournaments');

  /// Mappe TournamentState interne vers les valeurs status Firestore (admin).
  static String _stateToFirestoreStatus(TournamentState state) {
    switch (state) {
      case TournamentState.upcoming:
        return 'published';
      case TournamentState.active:
        return 'active';
      case TournamentState.finished:
        return 'ended';
      case TournamentState.cancelled:
        return 'cancelled';
    }
  }

  /// Récupère tous les tournois (ou filtrés par état).
  Future<List<TournamentModel>> getTournaments({TournamentState? state}) async {
    try {
      Query query = _tournamentsCollection.orderBy('startDate', descending: true);
      if (state != null) {
        query = query.where('status', isEqualTo: _stateToFirestoreStatus(state));
      }
      final snapshot = await query.get();
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return TournamentModel.fromMap(data);
      }).toList();
    } catch (e) {
      debugPrint('[TournamentRepo] Erreur getTournaments: $e');
      return [];
    }
  }

  /// Récupère un tournoi par son ID.
  Future<TournamentModel?> getTournament(String id) async {
    try {
      final doc = await _tournamentsCollection.doc(id).get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return TournamentModel.fromMap(data);
      }
      return null;
    } catch (e) {
      debugPrint('[TournamentRepo] Erreur getTournament: $e');
      return null;
    }
  }

  /// Stream des tournois en temps réel.
  Stream<List<TournamentModel>> watchTournaments({TournamentState? state}) {
    Query query = _tournamentsCollection.orderBy('startDate', descending: true);
    if (state != null) {
      query = query.where('status', isEqualTo: _stateToFirestoreStatus(state));
    }
    return query.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return TournamentModel.fromMap(data);
      }).toList();
    });
  }

  /// Crée un nouveau tournoi.
  Future<void> createTournament(TournamentModel tournament) async {
    try {
      final data = tournament.toMap();
      data['createdAt'] = FieldValue.serverTimestamp();
      data['updatedAt'] = FieldValue.serverTimestamp();
      await _tournamentsCollection.doc(tournament.id).set(data);
    } catch (e) {
      debugPrint('[TournamentRepo] Erreur createTournament: $e');
    }
  }

  /// Met à jour un tournoi.
  Future<void> updateTournament(TournamentModel tournament) async {
    try {
      final data = tournament.toMap();
      data['updatedAt'] = FieldValue.serverTimestamp();
      await _tournamentsCollection.doc(tournament.id).set(data, SetOptions(merge: true));
    } catch (e) {
      debugPrint('[TournamentRepo] Erreur updateTournament: $e');
    }
  }

  /// Incrémente le nombre de participants.
  ///
  /// Transaction: lecture fraîche du compteur puis +1 littéral, ce qui
  /// satisfait la règle Firestore
  /// `currentParticipants == resource.data.currentParticipants + 1`.
  /// L'échec est propagé (l'appelant doit le traiter — un compteur
  /// silencieusement non incrémenté fait réapparaître le bug « 0 joueur »).
  Future<void> incrementParticipants(String tournamentId) async {
    final docRef = _tournamentsCollection.doc(tournamentId);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(docRef);
      if (!snapshot.exists) return;
      final data = snapshot.data() as Map<String, dynamic>;
      final current = (data['currentParticipants'] as num?) ?? 0;
      transaction.update(docRef, {
        'currentParticipants': current + 1,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
