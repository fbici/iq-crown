import 'package:flutter/material.dart';
import '../../../models/achievement_model.dart';
import '../../../models/user_model.dart';
import '../../../repositories/achievement_repository.dart';
import '../../auth/providers/user_provider.dart';
import '../../millionaire/providers/millionaire_provider.dart';
import '../../daily_challenge/providers/daily_challenge_provider.dart';

enum AchievementCategory { all, progression, quiz, responses, millionnaire, leagues, coins, daily }

class AchievementProvider extends ChangeNotifier {
  final AchievementRepository _repository;
  final UserProvider _userProvider;
  final MillionaireProvider? _millionaireProvider;
  DailyChallengeProvider? _dailyChallengeProvider;

  AchievementProvider({
    AchievementRepository? repository,
    required UserProvider userProvider,
    MillionaireProvider? millionaireProvider,
    DailyChallengeProvider? dailyChallengeProvider,
  })  : _repository = repository ?? LocalAchievementRepository(),
        _userProvider = userProvider,
        _millionaireProvider = millionaireProvider,
        _dailyChallengeProvider = dailyChallengeProvider;

  List<AchievementModel> _achievements = [];
  bool _isLoading = false;
  AchievementCategory _selectedCategory = AchievementCategory.all;
  AchievementModel? _newlyUnlocked;
  bool _showPopup = false;

  List<AchievementModel> get achievements => _achievements;
  bool get isLoading => _isLoading;
  AchievementCategory get selectedCategory => _selectedCategory;
  AchievementModel? get newlyUnlocked => _newlyUnlocked;
  bool get showPopup => _showPopup;

  int get unlockedCount => _achievements.where((a) => a.unlocked).length;
  int get totalCount => _achievements.length;
  double get completionProgress =>
      totalCount > 0 ? unlockedCount / totalCount : 0;

  List<AchievementModel> get filteredAchievements {
    if (_selectedCategory == AchievementCategory.all) return _achievements;
    final categoryName = _selectedCategory.name;
    return _achievements
        .where((a) => a.category.toLowerCase() == categoryName)
        .toList();
  }

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    _achievements = await _repository.getAchievements();
    await checkAchievements();

    _isLoading = false;
    notifyListeners();
  }

  /// [millionaireSecurePrize] / [millionaireLevel] : état d'une partie de
  /// Millionnaire transmis par l'écran (le MillionaireProvider étant local à
  /// l'écran, il n'est pas injecté globalement).
  Future<void> checkAchievements({
    int? millionaireSecurePrize,
    int? millionaireLevel,
  }) async {
    final user = _userProvider.user;
    if (user == null) return;

    bool changed = false;

    // Progression
    changed |= _updateAchievement('level_5', user.level, 5);
    changed |= _updateAchievement('level_10', user.level, 10);
    changed |= _updateAchievement('level_25', user.level, 25);

    // Quiz
    changed |= _updateAchievement('games_10', user.gamesPlayed, 10);
    changed |= _updateAchievement('games_50', user.gamesPlayed, 50);
    changed |= _updateAchievement('games_100', user.gamesPlayed, 100);

    // Réponses
    changed |= _updateAchievement('correct_50', user.gamesWon, 50);
    changed |= _updateAchievement('correct_500', user.gamesWon, 500);

    // Ligues
    changed |= _updateAchievement(
        'league_silver',
        user.league == League.silver || user.league.index >= League.silver.index
            ? 1
            : 0,
        1);
    changed |= _updateAchievement(
        'league_gold',
        user.league == League.gold || user.league.index >= League.gold.index
            ? 1
            : 0,
        1);
    changed |= _updateAchievement(
        'league_platinum',
        user.league == League.platinum ||
                user.league.index >= League.platinum.index
            ? 1
            : 0,
        1);
    changed |= _updateAchievement(
        'league_diamond',
        user.league == League.diamond ||
                user.league.index >= League.diamond.index
            ? 1
            : 0,
        1);
    changed |= _updateAchievement(
        'league_legend', user.league == League.legend ? 1 : 0, 1);

    // Coins
    changed |= _updateAchievement('coins_1000', user.coins, 1000);
    changed |= _updateAchievement('coins_5000', user.coins, 5000);
    changed |= _updateAchievement('coins_10000', user.coins, 10000);

    // Millionnaire
    if (_millionaireProvider != null) {
      final mp = _millionaireProvider;
      changed |=
          _updateAchievement('millionaire_first_secure', mp.securePrize > 0 ? 1 : 0, 1);
      changed |= _updateAchievement(
          'millionaire_q10', mp.currentLevel >= 10 ? mp.currentLevel : 0, 10);
      changed |= _updateAchievement(
          'millionaire_win', mp.securePrize >= 1000000 ? 1 : 0, 1);
    } else if (millionaireSecurePrize != null) {
      changed |= _updateAchievement(
          'millionaire_first_secure', millionaireSecurePrize > 0 ? 1 : 0, 1);
      changed |= _updateAchievement(
          'millionaire_q10',
          (millionaireLevel ?? 0) >= 10 ? millionaireLevel! : 0,
          10);
      changed |= _updateAchievement(
          'millionaire_win', millionaireSecurePrize >= 1000000 ? 1 : 0, 1);
    }

    // Daily Challenge Streaks
    if (_dailyChallengeProvider != null) {
      final dp = _dailyChallengeProvider!;
      changed |= _updateAchievement('streak_3', dp.currentStreak, 3);
      changed |= _updateAchievement('streak_7', dp.currentStreak, 7);
      changed |= _updateAchievement('streak_30', dp.currentStreak, 30);
    }

    if (changed) {
      await _repository.saveAchievements(_achievements);
      notifyListeners();
    }
  }

  bool _updateAchievement(String id, int current, int target) {
    final index = _achievements.indexWhere((a) => a.id == id);
    if (index == -1) return false;

    final achievement = _achievements[index];
    if (achievement.unlocked) return false;

    final clampedCurrent = current.clamp(0, target);
    final progress = target > 0 ? clampedCurrent / target : 0.0;

    _achievements[index] = achievement.copyWith(
      current: clampedCurrent,
      target: target,
      progress: progress,
    );

    if (clampedCurrent >= target) {
      _achievements[index] = _achievements[index].copyWith(
        unlocked: true,
        unlockedAt: DateTime.now(),
        progress: 1.0,
        current: target,
      );
      _newlyUnlocked = _achievements[index];
      _showPopup = true;
      return true;
    }

    return false;
  }

  void setCategory(AchievementCategory category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void setDailyChallengeProvider(DailyChallengeProvider provider) {
    _dailyChallengeProvider = provider;
    notifyListeners();
  }

  void dismissPopup() {
    _showPopup = false;
    _newlyUnlocked = null;
    notifyListeners();
  }

  void reset() {
    _achievements = [];
    _selectedCategory = AchievementCategory.all;
    _newlyUnlocked = null;
    _showPopup = false;
    notifyListeners();
  }
}
