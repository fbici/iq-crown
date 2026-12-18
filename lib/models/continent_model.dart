import 'package:flutter/material.dart';

/// Modèle représentant un continent.
class ContinentModel {
  final String id;
  final String name;
  final String emoji;
  final Color color;
  final String description;

  const ContinentModel({
    required this.id,
    required this.name,
    required this.emoji,
    required this.color,
    required this.description,
  });

  ContinentModel copyWith({
    String? id,
    String? name,
    String? emoji,
    Color? color,
    String? description,
  }) {
    return ContinentModel(
      id: id ?? this.id,
      name: name ?? this.name,
      emoji: emoji ?? this.emoji,
      color: color ?? this.color,
      description: description ?? this.description,
    );
  }

  factory ContinentModel.fromMap(Map<String, dynamic> map) {
    return ContinentModel(
      id: map['id'] as String,
      name: map['name'] as String,
      emoji: map['emoji'] as String,
      color: Color(map['color'] as int),
      description: map['description'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'emoji': emoji,
      'color': color.toARGB32(),
      'description': description,
    };
  }

  static const List<ContinentModel> allContinents = [
    ContinentModel(
      id: 'africa',
      name: 'Afrique',
      emoji: '🌍',
      color: Color(0xFF4CAF50),
      description: 'Découvrez la richesse culturelle africaine',
    ),
    ContinentModel(
      id: 'asia',
      name: 'Asie',
      emoji: '🌏',
      color: Color(0xFFE53935),
      description: 'Explorez les merveilles de l\'Asie',
    ),
    ContinentModel(
      id: 'europe',
      name: 'Europe',
      emoji: '🌍',
      color: Color(0xFF1E88E5),
      description: 'Plongez dans l\'histoire européenne',
    ),
    ContinentModel(
      id: 'north_america',
      name: 'Amérique du Nord',
      emoji: '🌎',
      color: Color(0xFF8E24AA),
      description: 'Découvrez l\'Amérique du Nord',
    ),
    ContinentModel(
      id: 'south_america',
      name: 'Amérique du Sud',
      emoji: '🌎',
      color: Color(0xFFFF8F00),
      description: 'Explorez l\'Amérique du Sud',
    ),
    ContinentModel(
      id: 'oceania',
      name: 'Océanie',
      emoji: '🌊',
      color: Color(0xFF00ACC1),
      description: 'Découvrez l\'Océanie et ses îles',
    ),
    ContinentModel(
      id: 'antarctica',
      name: 'Antarctique',
      emoji: '🧊',
      color: Color(0xFFB0BEC5),
      description: 'Le continent de glace et de science',
    ),
  ];
}
