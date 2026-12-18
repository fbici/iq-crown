import 'package:cloud_firestore/cloud_firestore.dart';

class GameSessionModel {
  final String id;
  final String userId;
  final String mode;
  final String category;
  final int score;
  final int totalQuestions;
  final int correctAnswers;
  final DateTime? timestamp;
  final DateTime? createdAt;

  const GameSessionModel({
    required this.id,
    required this.userId,
    required this.mode,
    required this.category,
    this.score = 0,
    this.totalQuestions = 0,
    this.correctAnswers = 0,
    this.timestamp,
    this.createdAt,
  });

  double get accuracy =>
      totalQuestions > 0 ? (correctAnswers / totalQuestions) * 100 : 0;

  factory GameSessionModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return GameSessionModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      mode: data['mode'] ?? '',
      category: data['category'] ?? '',
      score: data['score'] ?? 0,
      totalQuestions: data['totalQuestions'] ?? 0,
      correctAnswers: data['correctAnswers'] ?? 0,
      timestamp: (data['timestamp'] as Timestamp?)?.toDate(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'mode': mode,
      'category': category,
      'score': score,
      'totalQuestions': totalQuestions,
      'correctAnswers': correctAnswers,
      'timestamp': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
