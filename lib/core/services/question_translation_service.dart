import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../../models/question_model.dart';
import 'hive_cache_service.dart';

/// Traduction Google Translate des questions, optimisée pour la latence :
///  - une question déjà pourvue de `translations[cible]` est ignorée ;
///  - les champs d'une question (texte + options + explication) partent dans
///    UNE seule requête HTTP au lieu d'une par champ ;
///  - les lots de 5 questions sont traités EN PARALLÈLE : 15 questions
///    => 3 requêtes concurrentes (~0,5 s) au lieu de ~90 séquentielles.
class QuestionTranslationService {
  static final QuestionTranslationService _instance = QuestionTranslationService._();
  factory QuestionTranslationService() => _instance;
  QuestionTranslationService._();

  final Map<String, Map<String, dynamic>> _memoryCache = {};

  static const int _batchSize = 5;

  static const Map<String, String> _langCodes = {
    'en': 'en', 'es': 'es', 'pt': 'pt', 'zh': 'zh-CN',
    'ar': 'ar', 'ja': 'ja', 'ko': 'ko', 'de': 'de',
    'hi': 'hi', 'ru': 'ru', 'sw': 'sw',
  };

  Future<List<QuestionModel>> translateQuestions({
    required List<QuestionModel> questions,
    required String targetLang,
  }) async {
    if (targetLang == 'fr' || questions.isEmpty) return questions;

    // 0) Questions déjà traduites par Firestore : getText() les lit telles
    //    quelles, inutile de passer par Google.
    final pending =
        questions.where((q) => !_hasTranslation(q, targetLang)).toList();
    if (pending.isEmpty) return questions;

    final results = <String, Map<String, dynamic>>{};
    final hive = HiveCacheService();

    // 1) Memory cache — instant
    for (final q in pending) {
      final cacheKey = '${q.id}_$targetLang';
      if (_memoryCache.containsKey(cacheKey)) {
        results[q.id] = _memoryCache[cacheKey]!;
      }
    }

    // 2) Hive persistent cache
    final stillMissing =
        pending.where((q) => !results.containsKey(q.id)).toList();
    for (final q in stillMissing) {
      final cacheKey = '${q.id}_$targetLang';
      try {
        final persisted = hive.getTranslation(cacheKey);
        if (persisted != null) {
          _memoryCache[cacheKey] = persisted;
          results[q.id] = persisted;
        }
      } catch (e) {
        debugPrint('[Translation] Hive read error $cacheKey: $e');
      }
    }

    // 3) Traduction des questions non en cache, par lots parallèles
    final uncached = pending.where((q) => !results.containsKey(q.id)).toList();
    if (uncached.isNotEmpty) {
      final batches = <List<QuestionModel>>[];
      for (var i = 0; i < uncached.length; i += _batchSize) {
        batches.add(
            uncached.sublist(i, (i + _batchSize).clamp(0, uncached.length)));
      }

      final batchResults = await Future.wait(
        batches.map((b) => _translateBatch(b, targetLang)),
      );

      final toPersist = <String, Map<String, dynamic>>{};
      for (final map in batchResults) {
        results.addAll(map);
        map.forEach((id, data) {
          if (!data.containsKey('error')) {
            toPersist['${id}_$targetLang'] = data;
          }
        });
      }
      if (toPersist.isNotEmpty) {
        try {
          await hive.putTranslations(toPersist);
        } catch (e) {
          debugPrint('[Translation] Hive write error: $e');
        }
      }
    }

    // 4) Apply to questions
    return questions.map((q) {
      if (results.containsKey(q.id)) {
        return _applyTranslations(q, targetLang, results[q.id]!);
      }
      return q;
    }).toList();
  }

  /// La question possède déjà une traduction exploitable pour [targetLang].
  bool _hasTranslation(QuestionModel q, String targetLang) {
    final t = q.translations?[targetLang];
    if (t is! Map<String, dynamic>) return false;
    final text = t['text'];
    return text is String && text.isNotEmpty;
  }

  /// Traduit un lot de questions en UNE seule requête : tous les champs sont
  /// joints par des retours à la ligne (préservés par Google Translate) puis
  /// re-découpés. Repli champ par champ si le décompte ne correspond pas.
  Future<Map<String, Map<String, dynamic>>> _translateBatch(
    List<QuestionModel> batch,
    String targetLang,
  ) async {
    final langCode = _langCodes[targetLang] ?? targetLang;

    final lines = <String>[];
    final counts = <String, int>{};
    for (final q in batch) {
      final fields = <String>[
        _sanitize(q.text),
        ...q.options.map(_sanitize),
        if (q.explanation != null && q.explanation!.isNotEmpty)
          _sanitize(q.explanation!),
      ];
      counts[q.id] = fields.length;
      lines.addAll(fields);
    }

    try {
      final translated = await _translateLines(lines, langCode);
      if (translated.length == lines.length) {
        return _sliceBatch(batch, counts, translated, targetLang);
      }
      debugPrint(
          '[Translation] Décompte inattendu (${translated.length}/${lines.length}) — repli');
    } catch (e) {
      debugPrint('[Translation] Lot échoué, repli: $e');
    }

    final fallback = <String, Map<String, dynamic>>{};
    for (final q in batch) {
      final entry = await _translateSingle(q, targetLang);
      fallback[entry.key] = entry.value;
    }
    return fallback;
  }

  /// Une seule requête HTTP pour toutes les lignes du lot.
  Future<List<String>> _translateLines(List<String> lines, String langCode) async {
    final joined = lines.join('\n');
    final uri = Uri.parse(
      'https://translate.googleapis.com/translate_a/single?client=gtx&sl=fr&tl=$langCode&dt=t&q=${Uri.encodeComponent(joined)}',
    );
    final response = await http.get(uri).timeout(const Duration(seconds: 15));
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final translated = (data[0] as List)
          .map((e) => (e[0] as String))
          .join();
      return translated
          .split('\n')
          .map((e) => e.endsWith('\r') ? e.substring(0, e.length - 1) : e)
          .toList();
    }
    throw Exception('Translation failed: ${response.statusCode}');
  }

  /// Découpe les lignes traduites en questions.
  Map<String, Map<String, dynamic>> _sliceBatch(
    List<QuestionModel> batch,
    Map<String, int> counts,
    List<String> translated,
    String targetLang,
  ) {
    final out = <String, Map<String, dynamic>>{};
    var index = 0;
    for (final q in batch) {
      final count = counts[q.id]!;
      if (index + count > translated.length) break;
      final fields = translated.sublist(index, index + count);
      index += count;

      final options = fields.sublist(1, 1 + q.options.length);
      String? explanation;
      if (q.explanation != null && q.explanation!.isNotEmpty) {
        explanation = fields[1 + q.options.length];
      }

      final data = <String, dynamic>{
        'text': fields[0],
        'options': jsonEncode(options),
        if (explanation != null) 'explanation': explanation,
      };
      _memoryCache['${q.id}_$targetLang'] = data;
      out[q.id] = data;
    }
    return out;
  }

  /// Un champ interne ne doit pas contenir de retour à la ligne (il sert de
  /// séparateur dans le lot).
  String _sanitize(String value) =>
      value.replaceAll('\r\n', ' ').replaceAll('\n', ' ').trim();

  QuestionModel _applyTranslations(
    QuestionModel q,
    String targetLang,
    Map<String, dynamic> data,
  ) {
    final optionsRaw = data['options'] as String? ?? '[]';
    final decoded = jsonDecode(optionsRaw);
    final List<String> translatedOptions;
    if (decoded is List) {
      translatedOptions = decoded.map((e) => e.toString()).toList();
    } else {
      translatedOptions = q.options;
    }

    final Map<String, dynamic> existing = {};
    if (q.translations != null) {
      q.translations!.forEach((key, value) {
        existing[key] = value;
      });
    }
    existing[targetLang] = {
      'text': data['text'] as String? ?? q.text,
      'options': translatedOptions,
      if (data['explanation'] != null) 'explanation': data['explanation'],
    };

    return q.copyWith(translations: existing);
  }

  /// Repli : une question par requête, champs groupés (méthode d'origine).
  Future<MapEntry<String, Map<String, dynamic>>> _translateSingle(
    QuestionModel q,
    String targetLang,
  ) async {
    try {
      final cacheKey = '${q.id}_$targetLang';
      final langCode = _langCodes[targetLang] ?? targetLang;

      final translatedText = await _translateText(q.text, langCode);
      final translatedOptions = <String>[];
      for (final opt in q.options) {
        final t = await _translateText(opt, langCode);
        translatedOptions.add(t);
      }

      String? translatedExplanation;
      if (q.explanation != null && q.explanation!.isNotEmpty) {
        translatedExplanation = await _translateText(q.explanation!, langCode);
      }

      final data = <String, dynamic>{
        'text': translatedText,
        'options': jsonEncode(translatedOptions),
        if (translatedExplanation != null) 'explanation': translatedExplanation,
      };

      _memoryCache[cacheKey] = data;
      return MapEntry(q.id, data);
    } catch (e) {
      debugPrint('[Translation] Error translating ${q.id}: $e');
      return MapEntry(q.id, {
        'text': q.text,
        'options': jsonEncode(q.options),
        'error': true,
      });
    }
  }

  Future<String> _translateText(String text, String targetLang) async {
    final uri = Uri.parse(
      'https://translate.googleapis.com/translate_a/single?client=gtx&sl=fr&tl=$targetLang&dt=t&q=${Uri.encodeComponent(text)}',
    );
    final response = await http.get(uri).timeout(const Duration(seconds: 10));
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final translated = (data[0] as List)
          .map((e) => (e[0] as String))
          .join();
      return translated;
    }
    throw Exception('Translation failed: ${response.statusCode}');
  }
}
