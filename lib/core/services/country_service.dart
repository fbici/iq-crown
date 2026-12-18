import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Détecte le pays du joueur via son adresse IP.
///
/// - Aucune permission Android requise (pas de géolocalisation).
/// - Appel HTTPS gratuit sans clé (ipwho.is), timeout 6 s.
/// - Résultat caché 30 jours dans SharedPreferences.
/// - Écrit `country` / `countryCode` dans `users/{uid}` (et le sync
///   suivant de l'utilisateur reprend les valeurs en cache).
class CountryService {
  CountryService._();

  static const String _kCountry = 'user_country';
  static const String _kCountryCode = 'user_country_code';
  static const String _kFetchedAt = 'user_country_fetched_at';
  static const Duration _refreshInterval = Duration(days: 30);
  static const Duration _timeout = Duration(seconds: 6);

  /// Récupère le pays (cache ou API) et, si [uid] est fourni, écrit
  /// directement dans le document utilisateur. Ne lève jamais d'erreur.
  static Future<void> ensureCountry({String? uid}) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final cached = prefs.getString(_kCountryCode);
      final fetchedAt = prefs.getInt(_kFetchedAt) ?? 0;
      final lastFetch = DateTime.fromMillisecondsSinceEpoch(fetchedAt);
      final isFresh = cached != null &&
          cached.isNotEmpty &&
          DateTime.now().difference(lastFetch) < _refreshInterval;

      if (isFresh) {
        if (uid != null && uid.isNotEmpty) {
          await _writeToFirestore(
            uid,
            prefs.getString(_kCountry) ?? '',
            cached,
          );
        }
        return;
      }

      final resp = await http
          .get(Uri.parse('https://ipwho.is/'))
          .timeout(_timeout);
      if (resp.statusCode != 200) return;

      final json = jsonDecode(resp.body) as Map<String, dynamic>;
      if (json['success'] == false) return;

      final country = (json['country'] as String?) ?? '';
      final code = (json['country_code'] as String?) ?? '';
      if (country.isEmpty) return;

      await prefs.setString(_kCountry, country);
      await prefs.setString(_kCountryCode, code);
      await prefs.setInt(
          _kFetchedAt, DateTime.now().millisecondsSinceEpoch);

      if (uid != null && uid.isNotEmpty) {
        await _writeToFirestore(uid, country, code);
      }
      debugPrint('[CountryService] Pays détecté: $country ($code)');
    } catch (e) {
      // Hors ligne / API indisponible : retenté au prochain lancement.
      debugPrint('[CountryService] Détection pays impossible: $e');
    }
  }

  static Future<void> _writeToFirestore(
    String uid,
    String country,
    String code,
  ) async {
    if (country.isEmpty) return;
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'country': country,
        'countryCode': code,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('[CountryService] Écriture Firestore impossible: $e');
    }
  }

  /// Pays en cache (pour l'inclure dans les syncs utilisateur).
  static Future<Map<String, String>?> readCached() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final country = prefs.getString(_kCountry);
      if (country == null || country.isEmpty) return null;
      return {
        'country': country,
        'countryCode': prefs.getString(_kCountryCode) ?? '',
      };
    } catch (_) {
      return null;
    }
  }
}
