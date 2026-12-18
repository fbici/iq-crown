import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'storage_service.dart';

/// File d'attente des parties dont la validation serveur a échoué.
///
/// Tant que `validateGameResult` est injoignable (hors ligne, CF en
/// panne), la partie est conservée localement puis rejouée au prochain
/// lancement. Le client ne crédite JAMAIS d'XP/coins lui-même :
/// tout crédit passe par la Cloud Function (audit P0-3).
class PendingGameQueue {
  static const _key = 'pending_game_validations';
  static const _maxEntries = 30;

  static Future<void> enqueue(Map<String, dynamic> payload) async {
    try {
      final items = await load();
      items.add({
        ...payload,
        'queuedAt': DateTime.now().toIso8601String(),
      });
      while (items.length > _maxEntries) {
        items.removeAt(0);
      }
      await StorageService().saveString(_key, jsonEncode(items));
    } catch (e) {
      debugPrint('[PendingGameQueue] enqueue failed: $e');
    }
  }

  static Future<List<Map<String, dynamic>>> load() async {
    try {
      final raw = await StorageService().getString(_key);
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map>()
          .map((e) => e.cast<String, dynamic>())
          .toList();
    } catch (e) {
      debugPrint('[PendingGameQueue] load failed: $e');
      return [];
    }
  }

  static Future<void> save(List<Map<String, dynamic>> items) async {
    try {
      if (items.isEmpty) {
        await StorageService().remove(_key);
      } else {
        await StorageService().saveString(_key, jsonEncode(items));
      }
    } catch (e) {
      debugPrint('[PendingGameQueue] save failed: $e');
    }
  }
}
