import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';

/// Service d'analytics et de tracking des événements IQ Crown.
/// Utilise Firebase Analytics pour le tracking.
class AnalyticsService {
  static final AnalyticsService _instance = AnalyticsService._internal();
  factory AnalyticsService() => _instance;
  AnalyticsService._internal();

  final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;

  FirebaseAnalytics get analytics => _analytics;

  /// Enregistre un événement personnalisé.
  void logEvent(String name, {Map<String, Object>? parameters}) {
    debugPrint('Analytics: $name ${parameters ?? ''}');
    _analytics.logEvent(name: name, parameters: parameters);
  }

  /// Enregistre l'écran actif.
  void logScreen(String screenName) {
    debugPrint('Analytics: screen → $screenName');
    _analytics.logScreenView(screenName: screenName);
  }

  // ── Événements Application ────────────────────────────────────────

  void logAppOpen() {
    _analytics.logAppOpen();
  }

  // ── Événements Authentification ──────────────────────────────────

  void logSignInGoogle() {
    logEvent('sign_in_google');
    _analytics.logLogin(loginMethod: 'google');
  }

  void logSignInGuest() {
    logEvent('sign_in_guest');
    _analytics.logLogin(loginMethod: 'anonymous');
  }

  void logSignOut() {
    logEvent('sign_out');
  }

  // ── Événements Quiz ──────────────────────────────────────────────

  void logQuizStarted({required String category}) {
    logEvent('quiz_started', parameters: {'category': category});
  }

  void logQuizCompleted({
    required int score,
    required int total,
    required String category,
    required int correctAnswers,
  }) {
    logEvent('quiz_completed', parameters: {
      'score': score,
      'total': total,
      'category': category,
      'correct_answers': correctAnswers,
      'accuracy': total > 0 ? (correctAnswers / total * 100).round() : 0,
    });
  }

  void logCategorySelected({required String category}) {
    logEvent('category_selected', parameters: {'category': category});
  }

  // ── Événements Millionnaire ──────────────────────────────────────

  void logMillionaireStarted() {
    logEvent('millionaire_started');
  }

  void logMillionaireCompleted({
    required int level,
    required int prize,
    required bool won,
  }) {
    logEvent('millionaire_completed', parameters: {
      'level': level,
      'prize': prize,
      'won': won,
    });
  }

  // ── Événements Défi du Jour ─────────────────────────────────────

  void logDailyChallengeStarted() {
    logEvent('daily_challenge_started');
  }

  void logDailyChallengeCompleted({
    required int score,
    required int correctAnswers,
    required bool isFirstCompletion,
  }) {
    logEvent('daily_challenge_completed', parameters: {
      'score': score,
      'correct_answers': correctAnswers,
      'is_first_completion': isFirstCompletion,
    });
  }

  // ── Événements Succès ───────────────────────────────────────────

  void logAchievementUnlocked({
    required String achievementId,
    required String achievementTitle,
  }) {
    logEvent('achievement_unlocked', parameters: {
      'achievement_id': achievementId,
      'achievement_title': achievementTitle,
    });
  }

  // ── Événements Progression ───────────────────────────────────────

  void logLevelUp({required int newLevel}) {
    logEvent('level_up', parameters: {'level': newLevel});
  }

  void logLeagueChanged({required String newLeague}) {
    logEvent('league_changed', parameters: {'league': newLeague});
  }

  // ── Événements Partage ───────────────────────────────────────────

  void logShare({required String contentType}) {
    logEvent('share', parameters: {'content_type': contentType});
  }

  // ── Utilitaires ──────────────────────────────────────────────────

  Future<void> setUserId(String? userId) async {
    await _analytics.setUserId(id: userId);
  }

  Future<void> setUserProperty({required String name, required String? value}) async {
    await _analytics.setUserProperty(name: name, value: value);
  }
}
