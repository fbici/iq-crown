/// Modèle représentant une question de quiz.
class QuestionModel {
  final String id;
  final String category;
  final String text;
  final List<String> options;
  final int correctIndex;
  final String? explanation;
  final int difficulty; // 1 = facile, 2 = moyen, 3 = difficile
  final int timeLimitSeconds;
  final String? continentId;
  final String? countryId;
  final String? imageUrl;
  final Map<String, dynamic>? translations;

  const QuestionModel({
    required this.id,
    required this.category,
    required this.text,
    required this.options,
    required this.correctIndex,
    this.explanation,
    this.difficulty = 1,
    this.timeLimitSeconds = 30,
    this.continentId,
    this.countryId,
    this.imageUrl,
    this.translations,
  });

  String getText(String locale) {
    if (translations != null && translations!.containsKey(locale)) {
      final t = translations![locale];
      if (t is Map<String, dynamic> && t['text'] != null) {
        return t['text'] as String;
      }
    }
    return text;
  }

  List<String> getOptions(String locale) {
    if (translations != null && translations!.containsKey(locale)) {
      final t = translations![locale];
      if (t is Map<String, dynamic> && t['options'] != null) {
        return List<String>.from(t['options'] as List);
      }
    }
    return options;
  }

  String? getExplanation(String locale) {
    if (translations != null && translations!.containsKey(locale)) {
      final t = translations![locale];
      if (t is Map<String, dynamic> && t['explanation'] != null) {
        return t['explanation'] as String;
      }
    }
    return explanation;
  }

  /// Crée une copie avec des champs modifiés.
  QuestionModel copyWith({
    String? id,
    String? category,
    String? text,
    List<String>? options,
    int? correctIndex,
    String? explanation,
    int? difficulty,
    int? timeLimitSeconds,
    String? continentId,
    String? countryId,
    String? imageUrl,
    Map<String, dynamic>? translations,
  }) {
    return QuestionModel(
      id: id ?? this.id,
      category: category ?? this.category,
      text: text ?? this.text,
      options: options ?? this.options,
      correctIndex: correctIndex ?? this.correctIndex,
      explanation: explanation ?? this.explanation,
      difficulty: difficulty ?? this.difficulty,
      timeLimitSeconds: timeLimitSeconds ?? this.timeLimitSeconds,
      continentId: continentId ?? this.continentId,
      countryId: countryId ?? this.countryId,
      imageUrl: imageUrl ?? this.imageUrl,
      translations: translations ?? this.translations,
    );
  }

  factory QuestionModel.fromMap(Map<String, dynamic> map) {
    return QuestionModel(
      id: map['id'] as String,
      category: map['category'] as String,
      text: map['text'] as String,
      options: List<String>.from(map['options'] as List),
      correctIndex: map['correctIndex'] as int,
      explanation: map['explanation'] as String?,
      difficulty: map['difficulty'] as int? ?? 1,
      timeLimitSeconds: map['timeLimitSeconds'] as int? ?? 30,
      continentId: map['continentId'] as String?,
      countryId: map['countryId'] as String?,
      imageUrl: map['imageUrl'] as String?,
      translations: map['translations'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'category': category,
      'text': text,
      'options': options,
      'correctIndex': correctIndex,
      'explanation': explanation,
      'difficulty': difficulty,
      'timeLimitSeconds': timeLimitSeconds,
      if (continentId != null) 'continentId': continentId,
      if (countryId != null) 'countryId': countryId,
      if (imageUrl != null) 'imageUrl': imageUrl,
      if (translations != null) 'translations': translations,
    };
  }
}
