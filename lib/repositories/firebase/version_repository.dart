import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../models/version_model.dart';
import '../../core/services/hive_cache_service.dart';

abstract class VersionRepository {
  Future<VersionModel> getVersionInfo(String platform);
}

class FirestoreVersionRepository implements VersionRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final HiveCacheService _cache = HiveCacheService();

  CollectionReference get _versionsCollection => _firestore.collection('versions');

  @override
  Future<VersionModel> getVersionInfo(String platform) async {
    try {
      final doc = await _versionsCollection.doc(platform).get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data() as Map<String, dynamic>;
        final version = VersionModel.fromMap(data);
        await _cache.cacheVersion(platform, data);
        return version;
      }
    } catch (e) {
      debugPrint('[VersionRepository] Erreur getVersionInfo: $e');
    }

    final cached = _cache.getCachedVersion(platform);
    if (cached != null) {
      return VersionModel.fromMap(cached);
    }

    return const VersionModel();
  }
}
