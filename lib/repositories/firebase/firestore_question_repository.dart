import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/question_model.dart';

abstract class FirestoreQuestionRepository {
  Future<List<QuestionModel>> getAllQuestions();
  Future<List<QuestionModel>> getQuestionsByCategory(String category);
  Future<List<QuestionModel>> getQuestionsByDifficulty(int difficulty);
  Future<QuestionModel?> getQuestionById(String id);
  Future<int> getTotalQuestionCount();
  Future<int> getCategoryQuestionCount(String category);
  Future<List<String>> getAllCategoryIds();
}

class FirestoreQuestionRepositoryImpl implements FirestoreQuestionRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<QuestionModel>? _cache;

  CollectionReference get _questionsCollection => _firestore.collection('questions');

  @override
  Future<List<QuestionModel>> getAllQuestions() async {
    if (_cache != null) return _cache!;

    try {
      final snapshot = await _questionsCollection.get();
      _cache = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return QuestionModel.fromMap(data);
      }).toList();
      return _cache!;
    } catch (e) {
      return [];
    }
  }

  @override
  Future<List<QuestionModel>> getQuestionsByCategory(String category) async {
    final all = await getAllQuestions();
    return all.where((q) => q.category == category).toList();
  }

  @override
  Future<List<QuestionModel>> getQuestionsByDifficulty(int difficulty) async {
    final all = await getAllQuestions();
    return all.where((q) => q.difficulty == difficulty).toList();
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

  void clearCache() {
    _cache = null;
  }
}
