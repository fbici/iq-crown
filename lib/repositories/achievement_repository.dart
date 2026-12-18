import 'dart:convert';
import '../models/achievement_model.dart';
import '../core/services/storage_service.dart';

abstract class AchievementRepository {
  Future<List<AchievementModel>> getAchievements();
  Future<void> saveAchievements(List<AchievementModel> achievements);
  Future<void> unlockAchievement(String id);
}

class LocalAchievementRepository implements AchievementRepository {
  final StorageService _storage;
  List<AchievementModel>? _cachedAchievements;

  LocalAchievementRepository({StorageService? storage})
      : _storage = storage ?? StorageService();

  @override
  Future<List<AchievementModel>> getAchievements() async {
    if (_cachedAchievements != null) return _cachedAchievements!;

    final json = await _storage.getString('achievements');
    if (json != null) {
      final list = jsonDecode(json) as List;
      _cachedAchievements = list.map((e) => AchievementModel.fromMap(e)).toList();
      return _cachedAchievements!;
    }

    _cachedAchievements = _getDefaultAchievements();
    await saveAchievements(_cachedAchievements!);
    return _cachedAchievements!;
  }

  @override
  Future<void> saveAchievements(List<AchievementModel> achievements) async {
    _cachedAchievements = achievements;
    final json = jsonEncode(achievements.map((e) => e.toMap()).toList());
    await _storage.saveString('achievements', json);
  }

  @override
  Future<void> unlockAchievement(String id) async {
    final achievements = await getAchievements();
    final index = achievements.indexWhere((a) => a.id == id);
    if (index != -1 && !achievements[index].unlocked) {
      achievements[index] = achievements[index].copyWith(
        unlocked: true,
        unlockedAt: DateTime.now(),
        progress: 1.0,
        current: achievements[index].target,
      );
      await saveAchievements(achievements);
    }
  }

  List<AchievementModel> _getDefaultAchievements() {
    // NOTE: Achievement titles/descriptions are in French as fallback defaults.
    // Localization should be handled at the UI/display level (e.g., in achievement_screen.dart)
    // by mapping achievement IDs to translated strings via AppLocalization.
    return [
      // Progression
      const AchievementModel(
        id: 'level_5',
        title: 'Apprenti',
        description: 'Atteindre le niveau 5',
        icon: 'star',
        category: 'Progression',
        target: 5,
      ),
      const AchievementModel(
        id: 'level_10',
        title: 'Confirmé',
        description: 'Atteindre le niveau 10',
        icon: 'star',
        category: 'Progression',
        target: 10,
      ),
      const AchievementModel(
        id: 'level_25',
        title: 'Expert',
        description: 'Atteindre le niveau 25',
        icon: 'star',
        category: 'Progression',
        target: 25,
      ),

      // Quiz
      const AchievementModel(
        id: 'games_10',
        title: 'Débutant',
        description: 'Jouer 10 parties',
        icon: 'quiz',
        category: 'Quiz',
        target: 10,
      ),
      const AchievementModel(
        id: 'games_50',
        title: 'Régulier',
        description: 'Jouer 50 parties',
        icon: 'quiz',
        category: 'Quiz',
        target: 50,
      ),
      const AchievementModel(
        id: 'games_100',
        title: 'Vétéran',
        description: 'Jouer 100 parties',
        icon: 'quiz',
        category: 'Quiz',
        target: 100,
      ),

      // Réponses
      const AchievementModel(
        id: 'correct_50',
        title: 'Bon sens',
        description: '50 bonnes réponses',
        icon: 'check',
        category: 'Réponses',
        target: 50,
      ),
      const AchievementModel(
        id: 'correct_500',
        title: 'Savant',
        description: '500 bonnes réponses',
        icon: 'check',
        category: 'Réponses',
        target: 500,
      ),

      // Millionnaire
      const AchievementModel(
        id: 'millionaire_first_secure',
        title: 'Premier gain',
        description: 'Obtenir un premier gain sécurisé',
        icon: 'shield',
        category: 'Millionnaire',
        target: 1,
      ),
      const AchievementModel(
        id: 'millionaire_q10',
        title: 'À deux doigts',
        description: 'Atteindre la question 10',
        icon: 'trending_up',
        category: 'Millionnaire',
        target: 10,
      ),
      const AchievementModel(
        id: 'millionaire_win',
        title: 'Millionnaire',
        description: 'Gagner 1 000 000',
        icon: 'emoji_events',
        category: 'Millionnaire',
        target: 1,
      ),

      // Ligues
      const AchievementModel(
        id: 'league_silver',
        title: 'Ligue Argent',
        description: 'Atteindre la ligue Argent',
        icon: 'shield',
        category: 'Ligues',
        target: 1,
      ),
      const AchievementModel(
        id: 'league_gold',
        title: 'Ligue Or',
        description: 'Atteindre la ligue Or',
        icon: 'emoji_events',
        category: 'Ligues',
        target: 1,
      ),
      const AchievementModel(
        id: 'league_platinum',
        title: 'Ligue Platine',
        description: 'Atteindre la ligue Platine',
        icon: 'diamond',
        category: 'Ligues',
        target: 1,
      ),
      const AchievementModel(
        id: 'league_diamond',
        title: 'Ligue Diamant',
        description: 'Atteindre la ligue Diamant',
        icon: 'diamond',
        category: 'Ligues',
        target: 1,
      ),
      const AchievementModel(
        id: 'league_legend',
        title: 'Légende',
        description: 'Atteindre la ligue Légende',
        icon: 'military_tech',
        category: 'Ligues',
        target: 1,
      ),

      // Coins
      const AchievementModel(
        id: 'coins_1000',
        title: 'Épargnant',
        description: 'Gagner 1 000 pièces',
        icon: 'attach_money',
        category: 'Coins',
        target: 1000,
      ),
      const AchievementModel(
        id: 'coins_5000',
        title: 'Riche',
        description: 'Gagner 5 000 pièces',
        icon: 'attach_money',
        category: 'Coins',
        target: 5000,
      ),
      const AchievementModel(
        id: 'coins_10000',
        title: 'Milliardaire',
        description: 'Gagner 10 000 pièces',
        icon: 'attach_money',
        category: 'Coins',
        target: 10000,
      ),

      // Daily Challenge Streaks
      const AchievementModel(
        id: 'streak_3',
        title: 'Régulier',
        description: '3 jours de suite',
        icon: 'local_fire_department',
        category: 'Daily',
        target: 3,
      ),
      const AchievementModel(
        id: 'streak_7',
        title: 'Imperturbable',
        description: '7 jours de suite',
        icon: 'local_fire_department',
        category: 'Daily',
        target: 7,
      ),
      const AchievementModel(
        id: 'streak_30',
        title: 'Légende du Daily',
        description: '30 jours de suite',
        icon: 'local_fire_department',
        category: 'Daily',
        target: 30,
      ),
    ];
  }
}
