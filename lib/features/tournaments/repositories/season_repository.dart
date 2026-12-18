import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/season_model.dart';

/// Repository pour la gestion des saisons dans Firestore.
class SeasonRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference get _seasonsCollection =>
      _firestore.collection('seasons');

  /// Récupère toutes les saisons.
  Future<List<SeasonModel>> getSeasons() async {
    try {
      final snapshot = await _seasonsCollection
          .orderBy('seasonNumber', descending: true)
          .get();
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return SeasonModel.fromMap(data);
      }).toList();
    } catch (e) {
      debugPrint('[SeasonRepo] Erreur getSeasons: $e');
      return [];
    }
  }

  /// Récupère la saison active.
  Future<SeasonModel?> getActiveSeason() async {
    try {
      final now = DateTime.now();
      final snapshot = await _seasonsCollection
          .where('state', isEqualTo: 'active')
          .limit(1)
          .get();
      if (snapshot.docs.isNotEmpty) {
        final data = snapshot.docs.first.data() as Map<String, dynamic>;
        data['id'] = snapshot.docs.first.id;
        return SeasonModel.fromMap(data);
      }
      return null;
    } catch (e) {
      debugPrint('[SeasonRepo] Erreur getActiveSeason: $e');
      return null;
    }
  }

  /// Stream de la saison active en temps réel.
  Stream<SeasonModel?> watchActiveSeason() {
    return _seasonsCollection
        .where('state', isEqualTo: 'active')
        .limit(1)
        .snapshots()
        .map((snapshot) {
      if (snapshot.docs.isNotEmpty) {
        final data = snapshot.docs.first.data() as Map<String, dynamic>;
        data['id'] = snapshot.docs.first.id;
        return SeasonModel.fromMap(data);
      }
      return null;
    });
  }

  /// Crée une nouvelle saison.
  Future<void> createSeason(SeasonModel season) async {
    try {
      final data = season.toMap();
      data['createdAt'] = FieldValue.serverTimestamp();
      data['updatedAt'] = FieldValue.serverTimestamp();
      await _seasonsCollection.doc(season.id).set(data);
    } catch (e) {
      debugPrint('[SeasonRepo] Erreur createSeason: $e');
    }
  }
}
