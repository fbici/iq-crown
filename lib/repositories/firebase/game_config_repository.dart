import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../models/game_config_model.dart';
import '../../core/services/hive_cache_service.dart';

abstract class GameConfigRepository {
  Future<GameConfigModel> loadConfig();
  Stream<GameConfigModel> configStream();
}

class FirestoreGameConfigRepository implements GameConfigRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final HiveCacheService _cache = HiveCacheService();

  DocumentReference get _configDoc => _firestore.collection('game_config').doc('current');

  @override
  Future<GameConfigModel> loadConfig() async {
    try {
      final doc = await _configDoc.get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data() as Map<String, dynamic>;
        final config = GameConfigModel.fromMap(data);
        await _cache.cacheGameConfig(data);
        return config;
      }
    } catch (e) {
      debugPrint('[GameConfigRepository] Erreur loadConfig: $e');
    }

    final cached = _cache.getCachedGameConfig();
    if (cached != null) {
      return GameConfigModel.fromMap(cached);
    }

    return const GameConfigModel();
  }

  @override
  Stream<GameConfigModel> configStream() {
    return _configDoc.snapshots().map((doc) {
      if (doc.exists && doc.data() != null) {
        final data = doc.data() as Map<String, dynamic>;
        _cache.cacheGameConfig(data);
        return GameConfigModel.fromMap(data);
      }
      return const GameConfigModel();
    });
  }
}
