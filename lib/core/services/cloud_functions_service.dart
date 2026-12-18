import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ValidatedGameResult {
  final int xpEarned;
  final int coinsEarned;
  final int newTotalXp;
  final int newCoins;
  final int gamesPlayed;
  final int gamesWon;
  final int bestScore;
  final double averageAccuracy;
  final double averageResponseTime;

  const ValidatedGameResult({
    required this.xpEarned,
    required this.coinsEarned,
    required this.newTotalXp,
    required this.newCoins,
    required this.gamesPlayed,
    required this.gamesWon,
    required this.bestScore,
    required this.averageAccuracy,
    required this.averageResponseTime,
  });

  factory ValidatedGameResult.fromJson(Map<String, dynamic> json) {
    return ValidatedGameResult(
      xpEarned: json['xpEarned'] as int? ?? 0,
      coinsEarned: json['coinsEarned'] as int? ?? 0,
      newTotalXp: json['newTotalXp'] as int? ?? 0,
      newCoins: json['newCoins'] as int? ?? 0,
      gamesPlayed: json['gamesPlayed'] as int? ?? 0,
      gamesWon: json['gamesWon'] as int? ?? 0,
      bestScore: json['bestScore'] as int? ?? 0,
      averageAccuracy: (json['averageAccuracy'] as num?)?.toDouble() ?? 0,
      averageResponseTime:
          (json['averageResponseTime'] as num?)?.toDouble() ?? 0,
    );
  }
}

class DailyChallengeSeed {
  final String date;
  final int seed;
  final int questionCount;

  const DailyChallengeSeed({
    required this.date,
    required this.seed,
    required this.questionCount,
  });

  factory DailyChallengeSeed.fromJson(Map<String, dynamic> json) {
    return DailyChallengeSeed(
      date: json['date'] as String? ?? '',
      seed: json['seed'] as int? ?? 0,
      questionCount: json['questionCount'] as int? ?? 15,
    );
  }
}

/// Résultat d'une opération wallet (ads / récompense quotidienne).
class WalletResult {
  final int earned;
  final int newCoins;

  const WalletResult({required this.earned, required this.newCoins});

  factory WalletResult.fromJson(Map<String, dynamic> json) {
    return WalletResult(
      earned: json['coinsEarned'] as int? ?? 0,
      newCoins: json['newCoins'] as int? ?? 0,
    );
  }
}

class CloudFunctionsService {
  static const _baseUrl =
      'https://us-central1-iq-arena-b7804.cloudfunctions.net';

  final FirebaseAuth _auth;
  final http.Client _client;

  CloudFunctionsService({
    FirebaseAuth? auth,
    http.Client? client,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _client = client ?? http.Client();

  Future<ValidatedGameResult> validateGameResult({
    required String mode,
    required int score,
    required int correctAnswers,
    required int totalQuestions,
    required double avgResponseTime,
    required int difficulty,
  }) async {
    final json = await _postAuthenticated(
      'validateGameResult',
      {
        'mode': mode,
        'score': score,
        'correctAnswers': correctAnswers,
        'totalQuestions': totalQuestions,
        'avgResponseTime': avgResponseTime,
        'difficulty': difficulty,
      },
    );
    return ValidatedGameResult.fromJson(json);
  }

  Future<void> submitGameSession({
    required String mode,
    required String category,
    required int score,
    required int totalQuestions,
    required int correctAnswers,
  }) async {
    await _postAuthenticated(
      'submitGameSession',
      {
        'mode': mode,
        'category': category,
        'score': score,
        'totalQuestions': totalQuestions,
        'correctAnswers': correctAnswers,
      },
    );
  }

  // ── Wallet (le client n'écrit plus coins/XP sur Firestore) ──────

  /// Débite [amount] coins côté serveur (achat boutique).
  /// Retourne le nouveau solde. Lève une erreur si solde insuffisant.
  Future<int> spendCoins(int amount) async {
    final json = await _postAuthenticated('spendCoins', {'amount': amount});
    return json['newCoins'] as int? ?? 0;
  }

  /// Crédite les coins d'une rewarded ad : le montant est calculé par
  /// le serveur (config admin + cooldown + quota quotidien).
  Future<WalletResult> grantAdCoins() async {
    final json = await _postAuthenticated('grantAdCoins', {});
    return WalletResult.fromJson(json);
  }

  /// Récompense quotidienne : montant et « une fois par jour » gérés
  /// par le serveur.
  Future<WalletResult> claimDailyReward() async {
    final json = await _postAuthenticated('claimDailyReward', {});
    return WalletResult.fromJson(json);
  }

  /// Pousse la progression d'un invité vers un compte fraîchement
  /// créé (une seule fois, bornée, côté serveur).
  Future<ValidatedGameResult> migrateGuestProgress({
    required int totalXp,
    required int coins,
    required int gamesPlayed,
    required int gamesWon,
    required int bestScore,
    required double averageAccuracy,
    required double averageResponseTime,
  }) async {
    final json = await _postAuthenticated(
      'migrateGuestProgress',
      {
        'totalXp': totalXp,
        'coins': coins,
        'gamesPlayed': gamesPlayed,
        'gamesWon': gamesWon,
        'bestScore': bestScore,
        'averageAccuracy': averageAccuracy,
        'averageResponseTime': averageResponseTime,
      },
    );
    return ValidatedGameResult.fromJson(json);
  }

  Future<DailyChallengeSeed> getDailyChallenge() async {
    final response = await _client
        .get(Uri.parse('$_baseUrl/getDailyChallenge'))
        .timeout(const Duration(seconds: 8));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError('getDailyChallenge failed: ${response.statusCode}');
    }

    return DailyChallengeSeed.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  /// Envoie un code de vérification à l'email de l'utilisateur connecté.
  Future<void> sendVerificationEmail() async {
    await _postAuthenticated('sendVerificationEmail', {});
  }

  /// Valide le code saisi ; l'email devient emailVerified côté Firebase.
  Future<void> verifyEmailCode(String code) async {
    await _postAuthenticated('verifyEmailCode', {'code': code});
  }

  /// Supprime définitivement le compte connecté (données Firestore +
  /// compte Firebase Auth). Exigence Google Play « in-app deletion ».
  Future<void> deleteAccount() async {
    await _postAuthenticated('deleteAccount', {});
  }

  Future<Map<String, dynamic>> _postAuthenticated(
    String functionName,
    Map<String, dynamic> body,
  ) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Firebase user is not authenticated');
    }

    final token = await user.getIdToken();
    final response = await _client
        .post(
          Uri.parse('$_baseUrl/$functionName'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      // Extrait le message d'erreur renvoyé par la fonction (error: "...").
      var message = '$functionName failed: ${response.statusCode}';
      try {
        final parsed = jsonDecode(response.body);
        if (parsed is Map && parsed['error'] != null) {
          message = parsed['error'].toString();
        }
      } catch (_) {}
      throw StateError(message);
    }

    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  static void logFailure(String operation, Object error) {
    debugPrint('[CloudFunctionsService] $operation failed: $error');
  }

  /// Transforme une exception technique en message utilisateur FR propre.
  /// Ne JAMAIS afficher `e.toString()` tel quel à l'utilisateur :
  /// `StateError.toString()` produit « Bad state: … » (visible sur
  /// /verify-email avant correction).
  static String friendlyError(Object error) {
    var msg = error.toString();
    for (final prefix in ['Bad state: ', 'StateError: ', 'Exception: ']) {
      if (msg.startsWith(prefix)) {
        msg = msg.substring(prefix.length);
        break;
      }
    }
    final lower = msg.toLowerCase();
    if (lower.contains('sendverificationemail')) {
      return 'Impossible d\u2019envoyer l\u2019email de vérification. Réessayez dans quelques instants.';
    }
    if (lower.contains('verifyemailcode')) {
      return 'Code invalide ou expiré. Demandez un nouveau code.';
    }
    if (lower.contains('deleteaccount')) {
      return 'La suppression du compte a échoué. Vérifiez votre connexion et réessayez.';
    }
    if (lower.contains('not authenticated')) {
      return 'Session expirée. Connectez-vous à nouveau.';
    }
    if (lower.contains('timeout') || lower.contains('d\u00e9lai d\u00e9pass\u00e9')) {
      return 'Délai dépassé — vérifiez votre connexion internet.';
    }
    if (lower.contains('socketexception') ||
        lower.contains('clientexception') ||
        lower.contains('networkrequestfailed') ||
        lower.contains('failed host lookup')) {
      return 'Erreur réseau — vérifiez votre connexion internet.';
    }
    if (lower.contains('failed: 404')) {
      return 'Service indisponible pour le moment. Réessayez plus tard.';
    }
    if (RegExp(r'failed: [45]\d\d').hasMatch(lower)) {
      return 'Le serveur a rencontré une erreur. Réessayez plus tard.';
    }
    return msg;
  }
}
