import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'hive_cache_service.dart';

/// Traduction Google Translate des noms d'éléments d'interface qui sont des
/// DONNÉES (catégories, continents, pays, catégories continentales) et non
/// des chaînes de localisation.
///
/// Même principe que [QuestionTranslationService] : mémoire + cache Hive,
/// lots regroupés (une seule requête HTTP par lot de noms) traités en
/// parallèle, repli nom par nom si le décompte des lignes ne correspond pas.
class NameTranslationService {
  static final NameTranslationService _instance = NameTranslationService._();
  factory NameTranslationService() => _instance;
  NameTranslationService._();

  final Map<String, String> _memoryCache = {};

  static const int _batchSize = 50;
  static const String _sep = '\u0001';
  static const String _lineSep = '\u0002';

  static const Map<String, String> _langCodes = {
    'en': 'en', 'es': 'es', 'pt': 'pt', 'zh': 'zh-CN',
    'ar': 'ar', 'ja': 'ja', 'ko': 'ko', 'de': 'de',
    'hi': 'hi', 'ru': 'ru', 'sw': 'sw',
  };

  String _key(String name, String targetLang) => '$targetLang$_sep$name';

  /// Table FR → traduit. Vide pour le français.
  Future<Map<String, String>> translateNames({
    required List<String> names,
    required String targetLang,
  }) async {
    if (targetLang == 'fr') return {};

    final unique = <String>[];
    final seen = <String>{};
    for (final raw in names) {
      final name = raw.trim();
      if (name.isNotEmpty && seen.add(name)) unique.add(name);
    }
    if (unique.isEmpty) return {};

    final results = <String, String>{};
    final pending = <String>[];
    final hive = HiveCacheService();

    for (final name in unique) {
      final key = _key(name, targetLang);
      final cached = _memoryCache[key];
      if (cached != null) {
        results[name] = cached;
        continue;
      }
      final persisted = hive.getNameTranslation(key);
      if (persisted != null) {
        _memoryCache[key] = persisted;
        results[name] = persisted;
      } else {
        pending.add(name);
      }
    }

    if (pending.isNotEmpty) {
      final langCode = _langCodes[targetLang] ?? targetLang;
      final batches = <List<String>>[];
      for (var i = 0; i < pending.length; i += _batchSize) {
        batches
            .add(pending.sublist(i, (i + _batchSize).clamp(0, pending.length)));
      }

      final translatedBatches = await Future.wait(
        batches.map((b) => _translateBatch(b, langCode)),
      );

      final toPersist = <String, String>{};
      for (final map in translatedBatches) {
        map.forEach((fr, tr) {
          results[fr] = tr;
          toPersist[_key(fr, targetLang)] = tr;
        });
      }
      if (toPersist.isNotEmpty) {
        try {
          await hive.putNameTranslations(toPersist);
        } catch (e) {
          debugPrint('[NameTranslation] Hive write error: $e');
        }
      }
    }

    return results;
  }

  /// Table déjà en cache (mémoire ou Hive), sans requête réseau.
  /// Retourne null dès qu'un nom manque — l'appelant utilisera alors
  /// [translateNames] de façon asynchrone.
  Map<String, String>? cachedNames(List<String> names, String targetLang) {
    if (targetLang == 'fr') return {};
    final out = <String, String>{};
    final hive = HiveCacheService();
    for (final raw in names) {
      final name = raw.trim();
      if (name.isEmpty) continue;
      final key = _key(name, targetLang);
      final value =
          _memoryCache[key] ?? hive.getNameTranslation(key);
      if (value == null) return null;
      out[name] = value;
    }
    return out;
  }

  Future<Map<String, String>> _translateBatch(
    List<String> names,
    String langCode,
  ) async {
    try {
      final lines = names.map(_sanitize).toList();
      final translated = await _translateLines(lines, langCode);
      if (translated.length == names.length) {
        final out = <String, String>{};
        for (var i = 0; i < names.length; i++) {
          final value = translated[i].trim();
          if (value.isNotEmpty) out[names[i]] = value;
        }
        return out;
      }
      debugPrint(
          '[NameTranslation] Décompte inattendu (${translated.length}/${names.length}) — repli unitaire');
    } catch (e) {
      debugPrint('[NameTranslation] Lot échoué, repli unitaire: $e');
    }

    // Repli : une requête par nom, parallèle par sous-lots de 10.
    final out = <String, String>{};
    for (var i = 0; i < names.length; i += 10) {
      final chunk = names.sublist(i, (i + 10).clamp(0, names.length));
      final resolved = await Future.wait(chunk.map((name) async {
        try {
          final lines = await _translateLines([_sanitize(name)], langCode);
          if (lines.isNotEmpty && lines.first.trim().isNotEmpty) {
            return MapEntry(name, lines.first.trim());
          }
        } catch (_) {
          // Le nom reste en français.
        }
        return null;
      }));
      for (final entry in resolved) {
        if (entry != null) out[entry.key] = entry.value;
      }
    }
    return out;
  }

  /// Une seule requête HTTP pour toutes les lignes (séparées par des
  /// retours à la ligne, préservés par Google Translate).
  Future<List<String>> _translateLines(
    List<String> lines,
    String langCode,
  ) async {
    final joined = lines.join('\n');
    final uri = Uri.parse(
      'https://translate.googleapis.com/translate_a/single?client=gtx&sl=fr&tl=$langCode&dt=t&q=${Uri.encodeComponent(joined)}',
    );
    final response = await http.get(uri).timeout(const Duration(seconds: 15));
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final translated =
          (data[0] as List).map((e) => (e[0] as String)).join();
      return translated
          .split('\n')
          .map((e) => e.endsWith('\r') ? e.substring(0, e.length - 1) : e)
          .toList();
    }
    throw Exception('Translation failed: ${response.statusCode}');
  }

  String _sanitize(String value) =>
      value.replaceAll('\r\n', ' ').replaceAll('\n', ' ').trim();

  /// Signature d'une liste de noms (détecte un changement de données).
  static String namesSignature(List<String> names) => names.join(_lineSep);
}
