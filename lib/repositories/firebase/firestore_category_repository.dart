import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../models/category_model.dart';

abstract class FirestoreCategoryRepository {
  Future<List<CategoryModel>> getAllCategories();
  Future<CategoryModel?> getCategoryById(String id);
  Future<void> saveCategory(CategoryModel category);
  Future<void> saveAllCategories(List<CategoryModel> categories);
}

class FirestoreCategoryRepositoryImpl implements FirestoreCategoryRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<CategoryModel>? _cache;

  CollectionReference get _categoriesCollection => _firestore.collection('categories');

  @override
  Future<List<CategoryModel>> getAllCategories() async {
    if (_cache != null) return _cache!;

    try {
      final snapshot = await _categoriesCollection.get();
      _cache = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return CategoryModel.fromMap(data);
      }).toList();
      return _cache!;
    } catch (e) {
      debugPrint('[FirestoreCategoryRepository] Erreur getAllCategories: $e');
      return [];
    }
  }

  @override
  Future<CategoryModel?> getCategoryById(String id) async {
    try {
      final doc = await _categoriesCollection.doc(id).get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return CategoryModel.fromMap(data);
      }
      return null;
    } catch (e) {
      debugPrint('[FirestoreCategoryRepository] Erreur getCategoryById: $e');
      return null;
    }
  }

  @override
  Future<void> saveCategory(CategoryModel category) async {
    try {
      final data = category.toMap();
      data['updatedAt'] = FieldValue.serverTimestamp();
      await _categoriesCollection.doc(category.id).set(data, SetOptions(merge: true));
    } catch (e) {
      debugPrint('[FirestoreCategoryRepository] Erreur saveCategory: $e');
    }
  }

  @override
  Future<void> saveAllCategories(List<CategoryModel> categories) async {
    try {
      final batch = _firestore.batch();
      for (final category in categories) {
        final data = category.toMap();
        data['updatedAt'] = FieldValue.serverTimestamp();
        batch.set(_categoriesCollection.doc(category.id), data, SetOptions(merge: true));
      }
      await batch.commit();
    } catch (e) {
      debugPrint('[FirestoreCategoryRepository] Erreur saveAllCategories: $e');
    }
  }

  void clearCache() {
    _cache = null;
  }
}
