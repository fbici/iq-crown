import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';

/// Service de cache Hive pour IQ Crown.
/// Fournit un stockage local rapide pour le mode hors ligne.
class HiveCacheService {
  static final HiveCacheService _instance = HiveCacheService._internal();
  factory HiveCacheService() => _instance;
  HiveCacheService._internal();

  static const String _questionsBox = 'questions_cache';
  static const String _categoriesBox = 'categories_cache';
  static const String _gameConfigBox = 'game_config_cache';
  static const String _eventsBox = 'events_cache';
  static const String _announcementsBox = 'announcements_cache';
  static const String _versionsBox = 'versions_cache';
  static const String _translationsBox = 'question_translations_cache';
  static const String _namesBox = 'name_translations_cache';

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    await Hive.initFlutter();
    await Hive.openBox(_questionsBox);
    await Hive.openBox(_categoriesBox);
    await Hive.openBox(_gameConfigBox);
    await Hive.openBox(_eventsBox);
    await Hive.openBox(_announcementsBox);
    await Hive.openBox(_versionsBox);
    await Hive.openBox(_translationsBox);
    await Hive.openBox(_namesBox);
    _initialized = true;
  }

  Box get _questions => Hive.box(_questionsBox);
  Box get _categories => Hive.box(_categoriesBox);
  Box get _gameConfig => Hive.box(_gameConfigBox);
  Box get _events => Hive.box(_eventsBox);
  Box get _announcements => Hive.box(_announcementsBox);
  Box get _versions => Hive.box(_versionsBox);
  Box get _translations => Hive.box(_translationsBox);
  Box get _names => Hive.box(_namesBox);

  // ── Question translations ─────────────────────────────────────────

  Map<String, dynamic>? getTranslation(String key) {
    final raw = _translations.get(key) as String?;
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<void> putTranslation(String key, Map<String, dynamic> data) async {
    await _translations.put(key, jsonEncode(data));
  }

  Future<void> putTranslations(Map<String, Map<String, dynamic>> entries) async {
    for (final e in entries.entries) {
      await _translations.put(e.key, jsonEncode(e.value));
    }
  }

  // ── Name translations (catégories, continents, pays…) ─────────────

  String? getNameTranslation(String key) {
    try {
      return _names.get(key) as String?;
    } catch (_) {
      return null;
    }
  }

  Future<void> putNameTranslations(Map<String, String> entries) async {
    for (final e in entries.entries) {
      await _names.put(e.key, e.value);
    }
  }

  // ── Questions ──────────────────────────────────────────────────────

  Future<void> cacheQuestions(List<Map<String, dynamic>> questions) async {
    await _questions.put('all', jsonEncode(questions));
    await _questions.put('timestamp', DateTime.now().toIso8601String());
  }

  List<Map<String, dynamic>>? getCachedQuestions() {
    final json = _questions.get('all') as String?;
    if (json == null) return null;
    final list = jsonDecode(json) as List;
    return list.cast<Map<String, dynamic>>();
  }

  DateTime? getQuestionsCacheTime() {
    final ts = _questions.get('timestamp') as String?;
    return ts != null ? DateTime.tryParse(ts) : null;
  }

  // ── Categories ────────────────────────────────────────────────────

  Future<void> cacheCategories(List<Map<String, dynamic>> categories) async {
    await _categories.put('all', jsonEncode(categories));
    await _categories.put('timestamp', DateTime.now().toIso8601String());
  }

  List<Map<String, dynamic>>? getCachedCategories() {
    final json = _categories.get('all') as String?;
    if (json == null) return null;
    final list = jsonDecode(json) as List;
    return list.cast<Map<String, dynamic>>();
  }

  DateTime? getCategoriesCacheTime() {
    final ts = _categories.get('timestamp') as String?;
    return ts != null ? DateTime.tryParse(ts) : null;
  }

  // ── Game Config ───────────────────────────────────────────────────

  Future<void> cacheGameConfig(Map<String, dynamic> config) async {
    await _gameConfig.put('current', jsonEncode(config));
    await _gameConfig.put('timestamp', DateTime.now().toIso8601String());
  }

  Map<String, dynamic>? getCachedGameConfig() {
    final json = _gameConfig.get('current') as String?;
    if (json == null) return null;
    return jsonDecode(json) as Map<String, dynamic>;
  }

  // ── Events ────────────────────────────────────────────────────────

  Future<void> cacheEvents(List<Map<String, dynamic>> events) async {
    await _events.put('all', jsonEncode(events));
    await _events.put('timestamp', DateTime.now().toIso8601String());
  }

  List<Map<String, dynamic>>? getCachedEvents() {
    final json = _events.get('all') as String?;
    if (json == null) return null;
    final list = jsonDecode(json) as List;
    return list.cast<Map<String, dynamic>>();
  }

  // ── Announcements ─────────────────────────────────────────────────

  Future<void> cacheAnnouncements(List<Map<String, dynamic>> announcements) async {
    await _announcements.put('all', jsonEncode(announcements));
    await _announcements.put('timestamp', DateTime.now().toIso8601String());
  }

  List<Map<String, dynamic>>? getCachedAnnouncements() {
    final json = _announcements.get('all') as String?;
    if (json == null) return null;
    final list = jsonDecode(json) as List;
    return list.cast<Map<String, dynamic>>();
  }

  // ── Versions ──────────────────────────────────────────────────────

  Future<void> cacheVersion(String platform, Map<String, dynamic> version) async {
    await _versions.put(platform, jsonEncode(version));
  }

  Map<String, dynamic>? getCachedVersion(String platform) {
    final json = _versions.get(platform) as String?;
    if (json == null) return null;
    return jsonDecode(json) as Map<String, dynamic>;
  }

  // ── Utilitaires ───────────────────────────────────────────────────

  Future<void> clearAll() async {
    await _questions.clear();
    await _categories.clear();
    await _gameConfig.clear();
    await _events.clear();
    await _announcements.clear();
    await _versions.clear();
  }
}
