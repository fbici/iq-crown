import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/category_model.dart';
import '../data/mock_categories.dart';
import '../core/services/hive_cache_service.dart';
import 'question_repository.dart';

abstract class CategoryRepository {
  Future<List<CategoryModel>> getAllCategories();
  Future<CategoryModel?> getCategoryById(String id);
  Future<int> getCategoryQuestionCount(String categoryId);
  Future<int> getTotalQuestionCount();
}

/// Repository Firestore avec cache Hive et fallback local.
class FirestoreCategoryRepository implements CategoryRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final QuestionRepository _questionRepository;
  final HiveCacheService _cache = HiveCacheService();
  List<CategoryModel>? _memoryCache;
  bool _useFirestore = true;

  CollectionReference get _categoriesCollection => _firestore.collection('categories');

  FirestoreCategoryRepository({QuestionRepository? questionRepository})
      : _questionRepository = questionRepository ?? FirestoreQuestionRepository();

  @override
  Future<List<CategoryModel>> getAllCategories() async {
    if (_memoryCache != null) return _memoryCache!;

    if (_useFirestore) {
      try {
        final snapshot = await _categoriesCollection.get();
        if (snapshot.docs.isNotEmpty) {
          _memoryCache = snapshot.docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            data['id'] = doc.id;
            return CategoryModel.fromMap(data);
          }).toList();
          await _cache.cacheCategories(
            _memoryCache!.map((c) => c.toMap()).toList(),
          );
          return _memoryCache!;
        }
      } catch (e) {
        debugPrint('[CategoryRepository] Erreur getAllCategories: $e');
        _useFirestore = false;
      }
    }

    return _getFromCacheOrLocal();
  }

  @override
  Future<CategoryModel?> getCategoryById(String id) async {
    if (_useFirestore) {
      try {
        final doc = await _categoriesCollection.doc(id).get();
        if (doc.exists && doc.data() != null) {
          final data = doc.data() as Map<String, dynamic>;
          data['id'] = doc.id;
          return CategoryModel.fromMap(data);
        }
      } catch (e) {
        debugPrint('[CategoryRepository] Erreur getCategoryById: $e');
      }
    }

    final all = await getAllCategories();
    try {
      return all.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<int> getCategoryQuestionCount(String categoryId) async {
    return _questionRepository.getCategoryQuestionCount(categoryId);
  }

  @override
  Future<int> getTotalQuestionCount() async {
    return _questionRepository.getTotalQuestionCount();
  }

  List<CategoryModel> _getFromCacheOrLocal() {
    final cached = _cache.getCachedCategories();
    if (cached != null && cached.isNotEmpty) {
      _memoryCache = cached.map((c) => CategoryModel.fromMap(c)).toList();
      return _memoryCache!;
    }
    return _getLocalCategories();
  }

  List<CategoryModel> _getLocalCategories() {
    return mockCategories;
  }

  void clearCache() {
    _memoryCache = null;
  }
}

class MockCategoryRepository extends FirestoreCategoryRepository {}
