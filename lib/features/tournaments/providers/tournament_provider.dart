import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/tournament_model.dart';
import '../models/tournament_leaderboard_entry.dart';
import '../models/tournament_participant.dart';
import '../repositories/tournament_repository.dart';
import '../repositories/tournament_leaderboard_repository.dart';
import '../../auth/providers/user_provider.dart';
import '../../auth/providers/firebase_auth_provider.dart';

/// Issue d'une tentative de jointure de tournoi.
enum TournamentJoinResult {
  /// Inscription créée (participant + compteur incrémenté).
  joined,

  /// L'inscription existait déjà: aucune écriture effectuée.
  alreadyJoined,

  /// Échec (pas de tournoi sélectionné, complet, erreur réseau…).
  failed,
}

/// Provider pour la gestion des tournois.
class TournamentProvider extends ChangeNotifier {
  final TournamentRepository _tournamentRepo;
  final TournamentLeaderboardRepository _leaderboardRepo;

  TournamentProvider({
    TournamentRepository? tournamentRepo,
    TournamentLeaderboardRepository? leaderboardRepo,
  })  : _tournamentRepo = tournamentRepo ?? TournamentRepository(),
        _leaderboardRepo = leaderboardRepo ?? TournamentLeaderboardRepository();

  // ── État ────────────────────────────────────────────────────────
  List<TournamentModel> _tournaments = [];
  TournamentModel? _selectedTournament;
  List<TournamentLeaderboardEntry> _leaderboard = [];
  int? _myRank;
  bool _isLoading = false;
  bool _isParticipating = false;
  StreamSubscription? _tournamentsSubscription;
  StreamSubscription? _leaderboardSubscription;

  /// Tournoi de la partie en cours (lancée depuis l'écran Tournois).
  /// Null quand la partie n'a pas été lancée depuis un tournoi.
  TournamentModel? _gameSessionTournament;

  /// Dernière mise à jour de score lancée (les écrans de résultat
  /// l'exécutent en post-frame ; l'écran de stats l'attend avant de
  /// relire le classement).
  Future<void>? _pendingScoreUpdate;

  // ── Getters ─────────────────────────────────────────────────────
  List<TournamentModel> get tournaments => _tournaments;
  TournamentModel? get selectedTournament => _selectedTournament;
  List<TournamentLeaderboardEntry> get leaderboard => _leaderboard;
  int? get myRank => _myRank;
  bool get isLoading => _isLoading;
  bool get isParticipating => _isParticipating;

  /// Tournoi associé à la partie en cours (voir [beginGameSession]).
  TournamentModel? get gameSessionTournament => _gameSessionTournament;

  /// Se résout quand la dernière mise à jour de score est terminée.
  Future<void> get scoreUpdateCompleted =>
      _pendingScoreUpdate ?? Future<void>.value();

  // ── Session de jeu (partie lancée depuis un tournoi) ────────────

  /// Marque [tournament] comme contexte de la partie qui va démarrer.
  /// L'écran de résultat affichera alors les stats de fin de partie.
  void beginGameSession(TournamentModel tournament) {
    _gameSessionTournament = tournament;
  }

  /// Termine la session : la prochaine partie (même mode) ne montre
  /// plus la carte de stats de tournoi.
  void endGameSession() {
    _gameSessionTournament = null;
  }

  // ── Accès repository (utilisé par la carte de stats) ────────────

  Future<Map<String, dynamic>?> fetchPlayerStats(
    String tournamentId,
    String userId,
  ) =>
      _leaderboardRepo.getPlayerStats(tournamentId, userId);

  Future<int?> fetchPlayerRank(String tournamentId, String userId) =>
      _leaderboardRepo.getPlayerRank(tournamentId, userId);

  List<TournamentModel> get activeTournaments =>
      _tournaments.where((t) => t.state == TournamentState.active).toList();

  List<TournamentModel> get upcomingTournaments =>
      _tournaments.where((t) => t.state == TournamentState.upcoming).toList();

  List<TournamentModel> get finishedTournaments =>
      _tournaments.where((t) => t.state == TournamentState.finished).toList();

  // ── Chargement ──────────────────────────────────────────────────

  Future<void> loadTournaments() async {
    _isLoading = true;
    notifyListeners();
    _tournaments = await _tournamentRepo.getTournaments();
    _isLoading = false;
    notifyListeners();
  }

  void watchTournaments() {
    _tournamentsSubscription?.cancel();
    _tournamentsSubscription = _tournamentRepo.watchTournaments().listen(
      (tournaments) {
        _tournaments = tournaments;
        notifyListeners();
      },
      onError: (e) {
        debugPrint('[TournamentProvider] Erreur stream: $e');
      },
    );
  }

  Future<void> selectTournament(TournamentModel tournament) async {
    _selectedTournament = tournament;
    notifyListeners();
    await loadLeaderboard(tournament.id);
  }

  Future<void> loadLeaderboard(String tournamentId) async {
    _leaderboard = await _leaderboardRepo.getLeaderboard(tournamentId);
    notifyListeners();
  }

  void watchLeaderboard(String tournamentId) {
    _leaderboardSubscription?.cancel();
    _leaderboardSubscription = _leaderboardRepo
        .watchLeaderboard(tournamentId)
        .listen((leaderboard) {
      _leaderboard = leaderboard;
      notifyListeners();
    }, onError: (e) {
      debugPrint('[TournamentProvider] Erreur stream leaderboard: $e');
    });
  }

  // ── Participation ───────────────────────────────────────────────

  /// Rejoint le tournoi sélectionné.
  ///
  /// [userId] doit être l'UID Firebase (`FirebaseAuthProvider.firebaseUser.uid`)
  /// et jamais l'id local UserProvider: le doc participant est nommé
  /// `${tournamentId}_$userId`, le même schéma que `updateScore`.
  ///
  /// Idempotent: si l'inscription existe déjà, on n'écrit rien (sinon le
  /// score serait remis à 0 par l'upsert et le compteur incrémenté 2×).
  Future<TournamentJoinResult> joinTournament(
    String userId,
    String username,
  ) async {
    if (_selectedTournament == null) return TournamentJoinResult.failed;

    final tournament = _selectedTournament!;

    if (tournament.maxParticipants != null &&
        tournament.currentParticipants >= tournament.maxParticipants!) {
      return TournamentJoinResult.failed;
    }

    final existing =
        await _leaderboardRepo.getPlayerStats(tournament.id, userId);
    if (existing != null) {
      _isParticipating = true;
      notifyListeners();
      return TournamentJoinResult.alreadyJoined;
    }

    final participant = TournamentParticipant(
      id: '${tournament.id}_$userId',
      userId: userId,
      username: username,
      tournamentId: tournament.id,
      joinedAt: DateTime.now(),
      lastPlayedAt: DateTime.now(),
    );

    await _leaderboardRepo.upsertParticipant(participant);

    // Le participant doit exister AVANT l'incrémentation: la règle
    // Firestore l'exige (exists sur `${tournamentId}_${uid}`).
    try {
      await _tournamentRepo.incrementParticipants(tournament.id);
    } catch (e) {
      // L'inscription (source de vérité) est déjà écrite: on journalise
      // l'échec du compteur au lieu d'échouer la jointure entière.
      debugPrint('[TournamentProvider] Échec incrementParticipants: $e');
    }

    // Journal d'activité (page back-office > Tournois > Journal).
    try {
      await FirebaseFirestore.instance.collection('tournament_activity').add({
        'tournamentId': tournament.id,
        'action': 'join',
        'uid': userId,
        'username': username,
        'details': 'a rejoint « ${tournament.name} »',
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('[TournamentProvider] Échec log activity: $e');
    }

    _isParticipating = true;
    notifyListeners();

    return TournamentJoinResult.joined;
  }

  Future<void> checkParticipation(String tournamentId, String userId) async {
    final stats = await _leaderboardRepo.getPlayerStats(tournamentId, userId);
    _isParticipating = stats != null;
    notifyListeners();
  }

  /// Met à jour le score d'un joueur — cumulatif (pas de remplacement).
  Future<void> updateScore({
    required String tournamentId,
    required String userId,
    required String username,
    required int score,
    required int correctAnswers,
    required int totalQuestions,
    required String league,
  }) async {
    // Lire le participant existant pour cumuler
    final existing = await _leaderboardRepo.getPlayerStats(tournamentId, userId);

    final prevGames = existing?['gamesPlayed'] as int? ?? 0;
    final prevCorrect = existing?['correctAnswers'] as int? ?? 0;
    final prevTotal = existing?['totalQuestions'] as int? ?? 0;
    final prevScore = existing?['score'] as int? ?? 0;

    // Les documents historiques n'avaient pas de totalQuestions:
    // plafonner à correctAnswers garantit correctAnswers <= totalQuestions
    // (requis par les règles Firestore).
    final baseTotal = prevTotal > prevCorrect ? prevTotal : prevCorrect;

    // Garder le meilleur score
    final newScore = score > prevScore ? score : prevScore;
    final newGames = prevGames + 1;
    final newCorrect = prevCorrect + correctAnswers;
    final newTotal = baseTotal + totalQuestions;
    final newAccuracy = newTotal > 0 ? (newCorrect / newTotal) * 100 : 0.0;

    // Conserver la date d'inscription d'origine (joinedAt ne doit pas
    // être écrasée à chaque mise à jour de score).
    DateTime originalJoinedAt = DateTime.now();
    final rawJoinedAt = existing?['joinedAt'];
    if (rawJoinedAt is String) {
      originalJoinedAt = DateTime.tryParse(rawJoinedAt) ?? originalJoinedAt;
    }

    final participant = TournamentParticipant(
      id: '${tournamentId}_$userId',
      userId: userId,
      username: username,
      tournamentId: tournamentId,
      score: newScore,
      gamesPlayed: newGames,
      correctAnswers: newCorrect,
      totalQuestions: newTotal,
      accuracy: newAccuracy,
      joinedAt: originalJoinedAt,
      lastPlayedAt: DateTime.now(),
      league: league,
    );

    await _leaderboardRepo.upsertParticipant(participant);
    await loadLeaderboard(tournamentId);
  }

  /// Appelé depuis les écrans de jeu après chaque partie.
  /// Cherche les tournois actifs dont le gameMode correspond et met à jour les scores.
  ///
  /// Le Future est conservé dans [_pendingScoreUpdate] : l'écran de
  /// stats de fin de partie l'attend avant de relire le classement.
  Future<void> updateScoreForCurrentMode({
    required String mode, // 'quiz', 'millionaire', 'continental', 'dailyChallenge'
    required int score,
    required int correctAnswers,
    required int totalQuestions,
    required BuildContext context,
  }) {
    final future = _updateScoreForCurrentMode(
      mode: mode,
      score: score,
      correctAnswers: correctAnswers,
      totalQuestions: totalQuestions,
      context: context,
    );
    _pendingScoreUpdate = future;
    return future;
  }

  Future<void> _updateScoreForCurrentMode({
    required String mode,
    required int score,
    required int correctAnswers,
    required int totalQuestions,
    required BuildContext context,
  }) async {
    // Récupérer les infos utilisateur AVANT tout await
    // (BuildContext non utilisé après une pause asynchrone).
    final userProvider = context.read<UserProvider>();
    final authProvider = context.read<FirebaseAuthProvider>();
    final user = userProvider.user;
    final firebaseUser = authProvider.firebaseUser;
    if (user == null || firebaseUser == null) return;

    // Les écrans de jeu peuvent appeler cette méthode sans être passés
    // par l'écran Tournois: charger la liste si elle est vide, sinon
    // aucun score n'est jamais enregistré.
    if (_tournaments.isEmpty) {
      try {
        await loadTournaments();
      } catch (e) {
        debugPrint('[TournamentProvider] Erreur loadTournaments: $e');
      }
    }

    // Mapper le mode string vers TournamentMode
    TournamentMode? tournamentMode;
    switch (mode) {
      case 'quiz':
        tournamentMode = TournamentMode.quiz;
        break;
      case 'millionaire':
        tournamentMode = TournamentMode.millionaire;
        break;
      case 'continental':
        tournamentMode = TournamentMode.continental;
        break;
      case 'dailyChallenge':
        tournamentMode = TournamentMode.dailyChallenge;
        break;
    }

    if (tournamentMode == null) return;

    // Trouver les tournois actifs correspondants
    final matchingTournaments = _tournaments.where((t) =>
        t.state == TournamentState.active &&
        (t.gameMode == tournamentMode || t.gameMode == TournamentMode.all));

    if (matchingTournaments.isEmpty) return;

    final userId = firebaseUser.uid;
    final username = user.username;

    for (final tournament in matchingTournaments) {
      // Seuls les joueurs INSCRITS comptent : sinon l'upsert créerait
      // un document participant fantôme sans incrémenter le compteur.
      final existing =
          await _leaderboardRepo.getPlayerStats(tournament.id, userId);
      if (existing == null) continue;

      await updateScore(
        tournamentId: tournament.id,
        userId: userId,
        username: username,
        score: score,
        correctAnswers: correctAnswers,
        totalQuestions: totalQuestions,
        league: user.league.name,
      );
    }
  }

  @override
  void dispose() {
    _tournamentsSubscription?.cancel();
    _leaderboardSubscription?.cancel();
    super.dispose();
  }
}
