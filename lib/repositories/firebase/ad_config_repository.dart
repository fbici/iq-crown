import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../models/ad_reward_config.dart';

abstract class AdConfigRepository {
  Future<AdRewardConfig> loadAdRewardConfig();
  Future<AdConfig> loadAdConfig();
  Stream<AdRewardConfig> adRewardConfigStream();
  Stream<AdConfig> adConfigStream();
}

class FirestoreAdConfigRepository implements AdConfigRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  DocumentReference get _adRewardsDoc =>
      _firestore.collection('game_config').doc('ad_rewards');
  DocumentReference get _adsDoc =>
      _firestore.collection('game_config').doc('ads');

  @override
  Future<AdRewardConfig> loadAdRewardConfig() async {
    try {
      final doc = await _adRewardsDoc.get();
      if (doc.exists && doc.data() != null) {
        return AdRewardConfig.fromMap(doc.data() as Map<String, dynamic>);
      }
    } catch (e) {
      debugPrint('[AdConfigRepository] Erreur loadAdRewardConfig: $e');
    }
    return const AdRewardConfig();
  }

  @override
  Future<AdConfig> loadAdConfig() async {
    try {
      final doc = await _adsDoc.get();
      if (doc.exists && doc.data() != null) {
        return AdConfig.fromMap(doc.data() as Map<String, dynamic>);
      }
    } catch (e) {
      debugPrint('[AdConfigRepository] Erreur loadAdConfig: $e');
    }
    return const AdConfig();
  }

  @override
  Stream<AdRewardConfig> adRewardConfigStream() {
    return _adRewardsDoc.snapshots().map((doc) {
      if (doc.exists && doc.data() != null) {
        return AdRewardConfig.fromMap(doc.data() as Map<String, dynamic>);
      }
      return const AdRewardConfig();
    });
  }

  @override
  Stream<AdConfig> adConfigStream() {
    return _adsDoc.snapshots().map((doc) {
      if (doc.exists && doc.data() != null) {
        return AdConfig.fromMap(doc.data() as Map<String, dynamic>);
      }
      return const AdConfig();
    });
  }
}
