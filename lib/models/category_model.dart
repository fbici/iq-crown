import 'package:flutter/material.dart';

/// Modèle représentant une catégorie de quiz.
class CategoryModel {
  final String id;
  final String name;
  final String description;
  final IconData icon;
  final Color color;
  final int questionCount;
  final bool isLocked;

  const CategoryModel({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.color,
    this.questionCount = 0,
    this.isLocked = false,
  });

  /// Instances `const` de MaterialIcons utilisées par les catégories.
  /// Le tree-shaking des icônes (release) refuse toute construction
  /// `IconData(...)` à l'exécution : on re-mappe le codePoint issu de
  /// Firestore vers ces instances constantes.
  static const List<IconData> _knownIcons = <IconData>[
    Icons.public,
    Icons.account_balance,
    Icons.map,
    Icons.science,
    Icons.computer,
    Icons.sports_soccer,
    Icons.sports_basketball,
    Icons.movie,
    Icons.tv,
    Icons.music_note,
    Icons.pets,
    Icons.eco,
    Icons.rocket,
    Icons.calculate,
    Icons.translate,
    Icons.sports_esports,
    Icons.devices,
    Icons.business_center,
    Icons.local_hospital,
    Icons.palette,
    Icons.emoji_events,
    Icons.attach_money,
    Icons.help_outline,
  ];

  /// Retourne l'instance const correspondant au [codePoint],
  /// ou une icône de repli si le codePoint est inconnu.
  static IconData _iconFor(int codePoint) {
    for (final icon in _knownIcons) {
      if (icon.codePoint == codePoint) return icon;
    }
    return Icons.help_outline;
  }

  factory CategoryModel.fromMap(Map<String, dynamic> map) {
    return CategoryModel(
      id: map['id'] as String,
      name: map['name'] as String,
      description: map['description'] as String? ?? '',
      icon: _iconFor(map['iconCodePoint'] as int),
      color: Color(map['color'] as int),
      questionCount: map['questionCount'] as int? ?? 0,
      isLocked: map['isLocked'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'iconCodePoint': icon.codePoint,
      'color': color.toARGB32(),
      'questionCount': questionCount,
      'isLocked': isLocked,
    };
  }

  CategoryModel copyWith({
    String? id,
    String? name,
    String? description,
    IconData? icon,
    Color? color,
    int? questionCount,
    bool? isLocked,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      questionCount: questionCount ?? this.questionCount,
      isLocked: isLocked ?? this.isLocked,
    );
  }
}
