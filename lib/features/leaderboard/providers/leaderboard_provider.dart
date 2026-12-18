import 'package:flutter/material.dart';
import '../../../repositories/firebase/leaderboard_repository.dart';

enum LeaderboardState { loading, error, empty, success }

class LeaderboardProvider extends ChangeNotifier {
  final LeaderboardRepository _repository;

  LeaderboardProvider({
    LeaderboardRepository? repository,
  }) : _repository = repository ?? FirestoreLeaderboardRepository();

  List<LeaderboardEntry> _entries = [];
  LeaderboardState _state = LeaderboardState.loading;
  LeaderboardTab _selectedTab = LeaderboardTab.xp;
  int _userRank = -1;
  String? _error;

  List<LeaderboardEntry> get entries => _entries;
  LeaderboardState get state => _state;
  LeaderboardTab get selectedTab => _selectedTab;
  int get userRank => _userRank;
  String? get error => _error;

  Future<void> loadLeaderboard(LeaderboardTab tab, {String? currentUserId}) async {
    _state = LeaderboardState.loading;
    _selectedTab = tab;
    _error = null;
    notifyListeners();

    try {
      _entries = await _repository.loadTopPlayers(tab);

      if (_entries.isEmpty) {
        _state = LeaderboardState.empty;
      } else {
        _state = LeaderboardState.success;
      }

      if (currentUserId != null) {
        _userRank = await _repository.getUserRank(currentUserId, tab);
      }
    } catch (e) {
      debugPrint('[LeaderboardProvider] Erreur loadLeaderboard: $e');
      _error = e.toString();
      _state = LeaderboardState.error;
    }

    notifyListeners();
  }

  Future<void> refresh({String? currentUserId}) async {
    await loadLeaderboard(_selectedTab, currentUserId: currentUserId);
  }

  void setTab(LeaderboardTab tab, {String? currentUserId}) {
    if (_selectedTab != tab) {
      loadLeaderboard(tab, currentUserId: currentUserId);
    }
  }

  String formatValue(int value, LeaderboardTab tab) {
    switch (tab) {
      case LeaderboardTab.xp:
        if (value >= 1000000) return '${(value / 1000000).toStringAsFixed(1)}M';
        if (value >= 1000) return '${(value / 1000).toStringAsFixed(1)}K';
        return '$value';
      case LeaderboardTab.level:
        return '$value';
      case LeaderboardTab.coins:
        if (value >= 1000000) return '${(value / 1000000).toStringAsFixed(1)}M';
        if (value >= 1000) return '${(value / 1000).toStringAsFixed(1)}K';
        return '$value';
      case LeaderboardTab.bestScore:
        return '$value';
    }
  }

  String getTabLabel(LeaderboardTab tab) {
    switch (tab) {
      case LeaderboardTab.xp:
        return 'XP';
      case LeaderboardTab.level:
        return 'Niveau';
      case LeaderboardTab.coins:
        return 'Coins';
      case LeaderboardTab.bestScore:
        return 'Score';
    }
  }
}
