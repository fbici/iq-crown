import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// État d'un tournoi (interne au jeu).
enum TournamentState { upcoming, active, finished, cancelled }

/// Mode de jeu autorisé dans un tournoi.
enum TournamentMode { quiz, millionaire, continental, dailyChallenge, all }

/// Modèle représentant un tournoi.
/// Lit les champs Firestore du panel admin (status, gameMode, icon emoji, color hex).
class TournamentModel {
  final String id;
  final String name;
  final String description;
  final String? imageUrl;
  final DateTime startDate;
  final DateTime endDate;
  final Color color;
  final String iconEmoji; // emoji string depuis le panel admin
  final TournamentState state;
  final TournamentMode gameMode; // mode unique (admin écrit 'gameMode')
  final List<String> allowedCategories;
  final List<String> allowedLanguages;
  final List<String> allowedLeagues;
  final int? maxParticipants;
  final int currentParticipants;
  final String? seasonId;
  final Map<String, dynamic> rewardsConfig; // récompenses 5 tiers
  final DateTime createdAt;
  final DateTime updatedAt;

  const TournamentModel({
    required this.id,
    required this.name,
    required this.description,
    this.imageUrl,
    required this.startDate,
    required this.endDate,
    this.color = const Color(0xFF00D4FF),
    this.iconEmoji = '🏆',
    this.state = TournamentState.upcoming,
    this.gameMode = TournamentMode.quiz,
    this.allowedCategories = const [],
    this.allowedLanguages = const [],
    this.allowedLeagues = const [],
    this.maxParticipants,
    this.currentParticipants = 0,
    this.seasonId,
    this.rewardsConfig = const {},
    required this.createdAt,
    required this.updatedAt,
  });

  Duration get timeRemaining {
    final now = DateTime.now();
    if (now.isAfter(endDate)) return Duration.zero;
    return endDate.difference(now);
  }

  double get progress {
    final total = endDate.difference(startDate).inSeconds;
    final elapsed = DateTime.now().difference(startDate).inSeconds;
    if (total <= 0) return 1.0;
    return (elapsed / total).clamp(0.0, 1.0);
  }

  bool get isActive {
    final now = DateTime.now();
    return now.isAfter(startDate) && now.isBefore(endDate);
  }

  TournamentModel copyWith({
    String? id,
    String? name,
    String? description,
    String? imageUrl,
    DateTime? startDate,
    DateTime? endDate,
    Color? color,
    String? iconEmoji,
    TournamentState? state,
    TournamentMode? gameMode,
    List<String>? allowedCategories,
    List<String>? allowedLanguages,
    List<String>? allowedLeagues,
    int? maxParticipants,
    int? currentParticipants,
    String? seasonId,
    Map<String, dynamic>? rewardsConfig,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return TournamentModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      color: color ?? this.color,
      iconEmoji: iconEmoji ?? this.iconEmoji,
      state: state ?? this.state,
      gameMode: gameMode ?? this.gameMode,
      allowedCategories: allowedCategories ?? this.allowedCategories,
      allowedLanguages: allowedLanguages ?? this.allowedLanguages,
      allowedLeagues: allowedLeagues ?? this.allowedLeagues,
      maxParticipants: maxParticipants ?? this.maxParticipants,
      currentParticipants: currentParticipants ?? this.currentParticipants,
      seasonId: seasonId ?? this.seasonId,
      rewardsConfig: rewardsConfig ?? this.rewardsConfig,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Mappe les statuts admin → états internes, en tenant compte des dates.
  ///
  /// - `active` → toujours active (choix explicite de l'admin, même si les
  ///   dates sont bizarres) ; passé la date de fin → finished.
  /// - `published` → auto-activation par les dates : avant startDate =
  ///   upcoming, pendant = active, après endDate = finished.
  ///   (Corrige le bug « resté bloqué en À venir » quand l'admin n'a pas
  ///   cliqué sur Activer ou que la sauvegarde n'a pas persisté.)
  /// - `draft` → masqué côté joueur (traité comme upcoming mais filtré).
  static TournamentState _mapStatus(
    String? status,
    DateTime startDate,
    DateTime endDate,
  ) {
    final now = DateTime.now();
    switch (status) {
      case 'active':
        return now.isAfter(endDate) ? TournamentState.finished : TournamentState.active;
      case 'ended':
        return TournamentState.finished;
      case 'cancelled':
        return TournamentState.cancelled;
      case 'published':
        if (now.isBefore(startDate)) return TournamentState.upcoming;
        if (now.isAfter(endDate)) return TournamentState.finished;
        return TournamentState.active;
      case 'draft':
      default:
        return TournamentState.upcoming;
    }
  }

  /// Mappe le gameMode admin → TournamentMode interne.
  static TournamentMode _mapGameMode(String? mode) {
    switch (mode) {
      case 'quiz':
        return TournamentMode.quiz;
      case 'millionaire':
        return TournamentMode.millionaire;
      case 'continental':
        return TournamentMode.continental;
      case 'daily':
        return TournamentMode.dailyChallenge;
      case 'mixed':
        return TournamentMode.all;
      default:
        return TournamentMode.quiz;
    }
  }

  /// Convertit une couleur hex string (#RRGGBB) en Color.
  static Color _parseColor(String? hex) {
    if (hex == null || hex.isEmpty) return const Color(0xFF00D4FF);
    final cleaned = hex.replaceFirst('#', '');
    try {
      return Color(int.parse('FF$cleaned', radix: 16));
    } catch (_) {
      return const Color(0xFF00D4FF);
    }
  }

  /// Parse une date Firestore tolérant : String ISO OU Timestamp
  /// (le panel admin écrit `serverTimestamp()` → Timestamp, les
  /// imports/REST écrivent des strings — les deux doivent marcher).
  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is String) return DateTime.tryParse(value);
    if (value is Timestamp) return value.toDate();
    return null;
  }

  factory TournamentModel.fromMap(Map<String, dynamic> map) {
    // Status : admin écrit 'status', Flutter ancien utilisait 'state'
    final statusStr = map['status'] as String? ?? map['state'] as String?;
    final startDate = _parseDate(map['startDate']) ?? DateTime.now();
    final endDate = _parseDate(map['endDate']) ?? DateTime.now();
    final state = _mapStatus(statusStr, startDate, endDate);

    // GameMode : admin écrit 'gameMode' (string unique), Flutter ancien 'allowedModes' (list)
    final gameModeStr = map['gameMode'] as String?;
    final gameMode = _mapGameMode(gameModeStr);

    // Color : admin écrit hex string '#RRGGBB', Flutter ancien int
    final color = _parseColor(map['color'] as String?);

    // Icon : admin écrit emoji string, Flutter ancien int codePoint
    final iconEmoji = map['icon'] as String? ?? '🏆';

    // Image : admin écrit 'image', Flutter ancien 'imageUrl'
    final imageUrl = map['image'] as String? ?? map['imageUrl'] as String?;

    return TournamentModel(
      id: map['id'] as String? ?? '',
      name: map['name'] as String? ?? '',
      description: map['description'] as String? ?? '',
      imageUrl: imageUrl,
      startDate: _parseDate(map['startDate']) ?? DateTime.now(),
      endDate: _parseDate(map['endDate']) ?? DateTime.now(),
      color: color,
      iconEmoji: iconEmoji,
      state: state,
      gameMode: gameMode,
      allowedCategories: List<String>.from(map['categories'] ?? map['allowedCategories'] ?? []),
      allowedLanguages: List<String>.from(map['languages'] ?? map['allowedLanguages'] ?? []),
      allowedLeagues: List<String>.from(map['leagues'] ?? map['allowedLeagues'] ?? []),
      maxParticipants: map['maxParticipants'] as int?,
      currentParticipants: map['currentParticipants'] as int? ?? 0,
      seasonId: map['seasonId'] as String?,
      rewardsConfig: Map<String, dynamic>.from(map['rewardsConfig'] ?? {}),
      createdAt: _parseDate(map['createdAt']) ?? DateTime.now(),
      updatedAt: _parseDate(map['updatedAt']) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'image': imageUrl,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate.toIso8601String(),
      'color': '#${color.value.toRadixString(16).padLeft(8, '0').substring(2)}',
      'icon': iconEmoji,
      'status': state.name == 'upcoming' ? 'published' : state.name == 'finished' ? 'ended' : state.name,
      'gameMode': gameMode.name == 'dailyChallenge' ? 'daily' : gameMode.name == 'all' ? 'mixed' : gameMode.name,
      'categories': allowedCategories,
      'languages': allowedLanguages,
      'leagues': allowedLeagues,
      'maxParticipants': maxParticipants,
      'currentParticipants': currentParticipants,
      'seasonId': seasonId,
      'rewardsConfig': rewardsConfig,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}
