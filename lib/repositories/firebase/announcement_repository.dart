import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../models/announcement_model.dart';
import '../../core/services/hive_cache_service.dart';

abstract class AnnouncementRepository {
  Future<List<AnnouncementModel>> getActiveAnnouncements();
  Future<List<AnnouncementModel>> getAllAnnouncements();
}

class FirestoreAnnouncementRepository implements AnnouncementRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final HiveCacheService _cache = HiveCacheService();

  CollectionReference get _announcementsCollection => _firestore.collection('announcements');

  @override
  Future<List<AnnouncementModel>> getActiveAnnouncements() async {
    final now = DateTime.now();
    try {
      final snapshot = await _announcementsCollection
          .where('enabled', isEqualTo: true)
          .where('startDate', isLessThanOrEqualTo: Timestamp.fromDate(now))
          .where('endDate', isGreaterThanOrEqualTo: Timestamp.fromDate(now))
          .orderBy('priority', descending: true)
          .get();

      final announcements = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return AnnouncementModel.fromMap(data);
      }).toList();

      await _cache.cacheAnnouncements(announcements.map((a) => a.toMap()).toList());
      return announcements;
    } catch (e) {
      debugPrint('[AnnouncementRepository] Erreur getActiveAnnouncements: $e');
      final cached = _cache.getCachedAnnouncements();
      if (cached != null) {
        return cached
            .map((a) => AnnouncementModel.fromMap(a))
            .where((a) => a.isActive)
            .toList();
      }
      return [];
    }
  }

  @override
  Future<List<AnnouncementModel>> getAllAnnouncements() async {
    try {
      final snapshot = await _announcementsCollection
          .orderBy('startDate', descending: true)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return AnnouncementModel.fromMap(data);
      }).toList();
    } catch (e) {
      debugPrint('[AnnouncementRepository] Erreur getAllAnnouncements: $e');
      final cached = _cache.getCachedAnnouncements();
      if (cached != null) {
        return cached.map((a) => AnnouncementModel.fromMap(a)).toList();
      }
      return [];
    }
  }
}
