import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../models/event_model.dart';
import '../../core/services/hive_cache_service.dart';

abstract class EventRepository {
  Future<List<EventModel>> getActiveEvents();
  Future<List<EventModel>> getAllEvents();
  Future<EventModel?> getEventById(String id);
}

class FirestoreEventRepository implements EventRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final HiveCacheService _cache = HiveCacheService();

  CollectionReference get _eventsCollection => _firestore.collection('events');

  @override
  Future<List<EventModel>> getActiveEvents() async {
    final now = DateTime.now();
    try {
      final snapshot = await _eventsCollection
          .where('enabled', isEqualTo: true)
          .where('startDate', isLessThanOrEqualTo: Timestamp.fromDate(now))
          .where('endDate', isGreaterThanOrEqualTo: Timestamp.fromDate(now))
          .get();

      final events = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return EventModel.fromMap(data);
      }).toList();

      await _cache.cacheEvents(events.map((e) => e.toMap()).toList());
      return events;
    } catch (e) {
      debugPrint('[EventRepository] Erreur getActiveEvents: $e');
      final cached = _cache.getCachedEvents();
      if (cached != null) {
        return cached.map((e) => EventModel.fromMap(e)).where((e) => e.isActive).toList();
      }
      return [];
    }
  }

  @override
  Future<List<EventModel>> getAllEvents() async {
    try {
      final snapshot = await _eventsCollection.orderBy('startDate', descending: true).get();
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return EventModel.fromMap(data);
      }).toList();
    } catch (e) {
      debugPrint('[EventRepository] Erreur getAllEvents: $e');
      final cached = _cache.getCachedEvents();
      if (cached != null) {
        return cached.map((e) => EventModel.fromMap(e)).toList();
      }
      return [];
    }
  }

  @override
  Future<EventModel?> getEventById(String id) async {
    try {
      final doc = await _eventsCollection.doc(id).get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return EventModel.fromMap(data);
      }
      return null;
    } catch (e) {
      debugPrint('[EventRepository] Erreur getEventById: $e');
      return null;
    }
  }
}
