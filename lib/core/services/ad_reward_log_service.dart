import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../../repositories/user_repository.dart';

/// Journalise les récompenses de publicités rewarded dans
/// `ad_reward_logs` (alimente les pages Statistiques/Historique du
/// back-office). Écriture best-effort: un échec ne doit jamais casser
/// le flux de récompense.
class AdRewardLogService {
  AdRewardLogService._();

  static Future<void> logReward({
    required String rewardType, // coins | xp | joker | time | chest | reroll
    required int rewardAmount,
    String adType = 'rewarded',
  }) async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;

      String username = '';
      try {
        final localUser = await LocalUserRepository().loadUser();
        username = localUser?.username ?? '';
      } catch (_) {
        // username facultatif
      }

      await FirebaseFirestore.instance.collection('ad_reward_logs').add({
        'uid': uid,
        'username': username,
        'adType': adType,
        'rewardType': rewardType,
        'rewardAmount': rewardAmount,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('[AdRewardLog] Échec écriture log: $e');
    }
  }
}
