import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../models/user_model.dart';
import '../../core/config/backend_mode.dart';
import '../../core/services/country_service.dart';
import '../../core/services/crashlytics_service.dart';

abstract class FirestoreUserRepository {
  Future<UserModel?> loadUser(String uid);
  Future<void> saveUser(UserModel user);
  Future<void> createUserIfNotExists(UserModel user);
  Future<void> syncUserToFirestore(UserModel user);
  Future<void> deleteAccountData(String uid);
}

class FirestoreUserRepositoryImpl implements FirestoreUserRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference get _usersCollection => _firestore.collection('users');

  @override
  Future<UserModel?> loadUser(String uid) async {
    try {
      final doc = await _usersCollection.doc(uid).get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = uid;

        if (data['createdAt'] is Timestamp) {
          data['createdAt'] = (data['createdAt'] as Timestamp).toDate().toIso8601String();
        }
        if (data['lastActiveAt'] is Timestamp) {
          data['lastActiveAt'] = (data['lastActiveAt'] as Timestamp).toDate().toIso8601String();
        }
        if (data['updatedAt'] is Timestamp) {
          data['updatedAt'] = (data['updatedAt'] as Timestamp).toDate().toIso8601String();
        }

        return UserModel.fromMap(data);
      }
      return null;
    } catch (e) {
      debugPrint('[FirestoreUserRepo] Erreur loadUser: $e');
      _logError('load_user', e.toString());
      return null;
    }
  }

  @override
  Future<void> saveUser(UserModel user) async {
    try {
      final data = user.toMap();
      data['updatedAt'] = FieldValue.serverTimestamp();
      data['lastActiveAt'] = FieldValue.serverTimestamp();
      await _usersCollection.doc(user.id).set(data, SetOptions(merge: true));
    } catch (e) {
      debugPrint('[FirestoreUserRepo] Erreur saveUser: $e');
      _logError('save_user', e.toString());
    }
  }

  @override
  Future<void> createUserIfNotExists(UserModel user) async {
    try {
      final doc = await _usersCollection.doc(user.id).get();
      if (!doc.exists) {
        final data = user.toMap();
        data['createdAt'] = FieldValue.serverTimestamp();
        data['updatedAt'] = FieldValue.serverTimestamp();
        data['lastActiveAt'] = FieldValue.serverTimestamp();
        data['status'] = 'active';
        data['totalXp'] = 0;
        data['coins'] = 0;
        data['gamesPlayed'] = 0;
        data['gamesWon'] = 0;
        data['bestScore'] = 0;
        data['averageAccuracy'] = 0.0;
        data['averageResponseTime'] = 0.0;
        await _usersCollection.doc(user.id).set(data);
        debugPrint('[FirestoreUserRepo] Utilisateur créé: ${user.id}');
      }
    } catch (e) {
      debugPrint('[FirestoreUserRepo] Erreur createUser: $e');
      _logError('create_user', e.toString());
    }
  }

  @override
  Future<void> syncUserToFirestore(UserModel user) async {
    try {
      // Champs de profil toujours synchronisés.
      // NOTE: 'status' est volontairement absent — seule l'admin
      // (back-office) le modifie (active/suspended/banned).
      final data = <String, dynamic>{
        'id': user.id,
        'username': user.username,
        'email': user.email,
        'updatedAt': FieldValue.serverTimestamp(),
        'lastActiveAt': FieldValue.serverTimestamp(),
      };

      // MODE INTÉRIMAIRE (kServerProgressEnabled = false) : les
      // Cloud Functions ne sont pas déployées → le client est
      // propriétaire de sa progression et la pousse ici (bornes
      // appliquées par firestore.rules). En mode serveur, ces champs
      // sont écrits UNIQUEMENT par les CF (audit P0-2) — jamais ici.
      if (!kServerProgressEnabled) {
        data.addAll({
          'totalXp': user.totalXp,
          'coins': user.coins,
          'level': user.level,
          'league': user.league.name,
          'bestScore': user.bestScore,
          'gamesPlayed': user.gamesPlayed,
          'gamesWon': user.gamesWon,
          'averageAccuracy': user.averageAccuracy,
          'averageResponseTime': user.averageResponseTime,
        });
      }

      // Pays détecté via IP (CountryService) — repris à chaque sync
      // pour les joueurs qui n'avaient pas encore été géolocalisés.
      final cachedCountry = await CountryService.readCached();
      if (cachedCountry != null) {
        data['country'] = cachedCountry['country'];
        data['countryCode'] = cachedCountry['countryCode'];
      }

      await _usersCollection.doc(user.id).set(data, SetOptions(merge: true));
    } catch (e) {
      debugPrint('[FirestoreUserRepo] Erreur syncUser: $e');
      _logError('sync_user', e.toString());
    }
  }

  /// Suppression complète des données Firestore du compte (exigence
  /// Play Store « in-app deletion ») — MODE INTÉRIMAIRE : effectuée
  /// côté client, erreurs ignorées au mieux (une donnée orpheline
  /// reste préférable à un échec de suppression du compte).
  @override
  Future<void> deleteAccountData(String uid) async {
    // 1. Notifications (sous-collection — pas supprimée avec le doc).
    try {
      final notifs = await _usersCollection
          .doc(uid)
          .collection('notifications')
          .get();
      final batch = _firestore.batch();
      for (final doc in notifs.docs) {
        batch.delete(doc.reference);
      }
      if (notifs.docs.isNotEmpty) await batch.commit();
    } catch (e) {
      debugPrint('[FirestoreUserRepo] delete notifications: $e');
    }

    // 2. Le document utilisateur lui-même.
    try {
      await _usersCollection.doc(uid).delete();
    } catch (e) {
      debugPrint('[FirestoreUserRepo] delete user doc: $e');
      _logError('delete_account', e.toString());
    }
  }

  void _logError(String tag, String message) {
    try {
      CrashlyticsService().recordError(
        Exception('FirestoreUserRepo/$tag: $message'),
        StackTrace.empty,
        reason: 'firestore_user_$tag',
      );
    } catch (_) {}
  }
}
