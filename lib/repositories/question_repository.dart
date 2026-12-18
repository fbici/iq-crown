import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/question_model.dart';
import '../data/mock_questions.dart';
import '../data/questions/football_questions.dart';
import '../data/questions/basketball_questions.dart';
import '../data/questions/cinema_questions.dart';
import '../data/questions/tv_series_questions.dart';
import '../data/questions/music_questions.dart';
import '../data/questions/animals_questions.dart';
import '../data/questions/nature_questions.dart';
import '../data/questions/space_questions.dart';
import '../data/questions/math_questions.dart';
import '../data/questions/languages_questions.dart';
import '../data/questions/video_games_questions.dart';
import '../data/questions/technology_questions.dart';
import '../data/questions/business_questions.dart';
import '../data/questions/medicine_questions.dart';
import '../data/questions/art_questions.dart';
import '../data/continental/continental_questions.dart';
import '../core/services/hive_cache_service.dart';

abstract class QuestionRepository {
  Future<List<QuestionModel>> getAllQuestions();
  Future<List<QuestionModel>> getQuestionsByCategory(String category);
  Future<List<QuestionModel>> getQuestionsByDifficulty(int difficulty);
  Future<List<QuestionModel>> getQuestionsByCountry(String countryId);
  Future<List<QuestionModel>> getQuestionsPaginated({int limit = 20, int offset = 0});
  Future<QuestionModel?> getQuestionById(String id);
  Future<int> getTotalQuestionCount();
  Future<int> getCategoryQuestionCount(String category);
  Future<List<String>> getAllCategoryIds();
}

/// Repository Firestore avec cache Hive et fallback local.
class FirestoreQuestionRepository implements QuestionRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final HiveCacheService _cache = HiveCacheService();
  List<QuestionModel>? _memoryCache;
  bool _useFirestore = true;

  CollectionReference get _questionsCollection => _firestore.collection('questions');

  @override
  Future<List<QuestionModel>> getAllQuestions() async {
    if (_memoryCache != null) return _memoryCache!;

    if (_useFirestore) {
      try {
        final snapshot = await _questionsCollection.limit(1).get();
        if (snapshot.docs.isNotEmpty) {
          final allSnapshot = await _questionsCollection.get();
          _memoryCache = allSnapshot.docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            data['id'] = doc.id;
            return QuestionModel.fromMap(data);
          }).toList();
          await _cache.cacheQuestions(
            _memoryCache!.map((q) => q.toMap()).toList(),
          );
          return _memoryCache!;
        }
      } catch (e) {
        debugPrint('[QuestionRepo] Firestore indisponible, fallback local: $e');
        _useFirestore = false;
      }
    }

    return _getFromCacheOrLocal();
  }

  @override
  Future<List<QuestionModel>> getQuestionsByCategory(String category) async {
    if (_useFirestore) {
      try {
        final snapshot = await _questionsCollection
            .where('category', isEqualTo: category)
            .get();
        if (snapshot.docs.isNotEmpty) {
          return snapshot.docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            data['id'] = doc.id;
            return QuestionModel.fromMap(data);
          }).toList();
        }
      } catch (e) {
        debugPrint('[QuestionRepo] Firestore category query error: $e');
      }
    }
    final all = await getAllQuestions();
    return all.where((q) => q.category == category).toList();
  }

  /// Questions de base uniquement (hors questions continentales, qui portent
  /// un countryId). Utilisé par le mode Millionnaire.
  @override
  Future<List<QuestionModel>> getQuestionsByDifficulty(int difficulty) async {
    if (_useFirestore) {
      try {
        final snapshot = await _questionsCollection
            .where('difficulty', isEqualTo: difficulty)
            .get();
        if (snapshot.docs.isNotEmpty) {
          final results = snapshot.docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            data['id'] = doc.id;
            return QuestionModel.fromMap(data);
          }).where((q) => q.countryId == null).toList();
          if (results.isNotEmpty) return results;
        }
      } catch (e) {
        debugPrint('[QuestionRepo] Firestore difficulty query error: $e');
      }
    }
    final all = await getAllQuestions();
    return all
        .where((q) => q.difficulty == difficulty && q.countryId == null)
        .toList();
  }

  Future<List<QuestionModel>> getQuestionsByCountry(String countryId) async {
    if (_useFirestore) {
      try {
        final snapshot = await _questionsCollection
            .where('countryId', isEqualTo: countryId)
            .get();
        if (snapshot.docs.isNotEmpty) {
          return snapshot.docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            data['id'] = doc.id;
            return QuestionModel.fromMap(data);
          }).toList();
        }
      } catch (e) {
        debugPrint('[QuestionRepo] Firestore country query error: $e');
      }
    }
    final all = await getAllQuestions();
    return all.where((q) => q.countryId == countryId).toList();
  }

  Future<List<QuestionModel>> getQuestionsByDifficulties(List<int> difficulties) async {
    if (_useFirestore) {
      try {
        final results = <QuestionModel>[];
        for (final d in difficulties) {
          final snapshot = await _questionsCollection
              .where('difficulty', isEqualTo: d)
              .get();
          results.addAll(snapshot.docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            data['id'] = doc.id;
            return QuestionModel.fromMap(data);
          }).where((q) => q.countryId == null));
        }
        if (results.isNotEmpty) return results;
      } catch (e) {
        debugPrint('[QuestionRepo] Firestore multi-difficulty query error: $e');
      }
    }
    final all = await getAllQuestions();
    return all
        .where((q) => difficulties.contains(q.difficulty) && q.countryId == null)
        .toList();
  }

  @override
  Future<List<QuestionModel>> getQuestionsPaginated({int limit = 20, int offset = 0}) async {
    final all = await getAllQuestions();
    final start = offset.clamp(0, all.length);
    final end = (start + limit).clamp(0, all.length);
    return all.sublist(start, end);
  }

  @override
  Future<QuestionModel?> getQuestionById(String id) async {
    final all = await getAllQuestions();
    try {
      return all.firstWhere((q) => q.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<int> getTotalQuestionCount() async {
    final all = await getAllQuestions();
    return all.length;
  }

  @override
  Future<int> getCategoryQuestionCount(String category) async {
    final all = await getAllQuestions();
    return all.where((q) => q.category == category).length;
  }

  @override
  Future<List<String>> getAllCategoryIds() async {
    final all = await getAllQuestions();
    return all.map((q) => q.category).toSet().toList();
  }

  List<QuestionModel> _getFromCacheOrLocal() {
    final cached = _cache.getCachedQuestions();
    if (cached != null && cached.isNotEmpty) {
      _memoryCache = cached.map((q) => QuestionModel.fromMap(q)).toList();
      return _memoryCache!;
    }
    return _getLocalQuestions();
  }

  List<QuestionModel> _getLocalQuestions() {
    return [
      ...mockQuestions,
      ...footballQuestions,
      ...basketballQuestions,
      ...cinemaQuestions,
      ...tvSeriesQuestions,
      ...musicQuestions,
      ...animalsQuestions,
      ...natureQuestions,
      ...spaceQuestions,
      ...mathQuestions,
      ...languagesQuestions,
      ...videoGamesQuestions,
      ...technologyQuestions,
      ...businessQuestions,
      ...medicineQuestions,
      ...artQuestions,
      ...allContinentalQuestions,
    ];
  }

  void clearCache() {
    _memoryCache = null;
  }
}

class MockQuestionRepository extends FirestoreQuestionRepository {}
