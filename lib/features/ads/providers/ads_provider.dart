import 'package:flutter/material.dart';
import '../../../core/services/ads/admob_service.dart';
import '../../../core/services/ad_reward_log_service.dart';
import 'ad_config_provider.dart';

/// État de chargement d'une publicité.
enum AdState { idle, loading, loaded, failed, disposed }

/// Provider pour la gestion des publicités dans l'app.
///
/// Gère :
/// - Les rewarded ads (vidéo récompense)
/// - Les interstitials (écrans intermédiaires)
/// - Le compteur d'interstitials (max 1 toutes les 3 parties)
/// - Le dialogue de récompense premium
///
/// Les toggles admin (game_config/ads : adsEnabled, rewardedEnabled,
/// interstitialEnabled…) sont appliqués ici, au point d'affichage unique.
class AdsProvider extends ChangeNotifier {
  AdsProvider({AdConfigProvider? adConfig})
      : _adConfig = adConfig ?? AdConfigProvider();

  final AdMobService _adMobService = AdMobService();
  final AdConfigProvider _adConfig;

  // ── État ────────────────────────────────────────────────────────
  AdState _rewardedState = AdState.idle;
  AdState _interstitialState = AdState.idle;
  int _gamesSinceLastInterstitial = 0;

  // ── Getters ─────────────────────────────────────────────────────
  AdState get rewardedState => _rewardedState;
  AdState get interstitialState => _interstitialState;
  int get gamesSinceLastInterstitial => _gamesSinceLastInterstitial;

  // ── Initialisation ──────────────────────────────────────────────

  /// Initialise AdMob au démarrage de l'app.
  Future<void> initialize() async {
    await _adMobService.initialize();
  }

  // ── Rewarded Ads ────────────────────────────────────────────────

  /// Précharge une pub rewarded.
  /// L'état reflète la réalité : `loaded` seulement si la pub est déjà
  /// prête, sinon `loading` (résolu plus tard par `showRewarded`) —
  /// ne jamais annoncer `loaded` avant le callback du SDK (audit P1-8).
  void preloadRewarded() {
    _adMobService.preloadRewardedAd();
    _rewardedState =
        _adMobService.isRewardedReady ? AdState.loaded : AdState.loading;
    notifyListeners();
  }

  /// Affiche une pub rewarded avec récompense.
  ///
  /// Utilisations :
  /// - Doubler les XP/Coins
  /// - Sauver le streak quotidien
  /// - Recevoir un joker
  ///
  /// [onRewardEarned] est appelé UNIQUEMENT quand Google confirme
  /// que la vidéo a été entièrement regardée.
  ///
  /// Si [rewardType] est fourni, la récompense est journalisée dans
  /// `ad_reward_logs` (statistiques de monétisation du back-office).
  ///
  /// Retourne `false` sans rien afficher si les rewarded ads sont
  /// désactivées côté admin (game_config/ads).
  Future<bool> showRewarded({
    required Function onRewardEarned,
    String? rewardType,
    int rewardAmount = 0,
  }) async {
    if (!_adConfig.rewardedEnabled) {
      _rewardedState = AdState.failed;
      notifyListeners();
      return false;
    }

    _rewardedState = AdState.loading;
    notifyListeners();

    final result = await _adMobService.showRewardedAd(
      onRewardEarned: onRewardEarned,
    );

    if (result && rewardType != null) {
      // Best-effort: journalisation asynchrone sans blocage du flux.
      AdRewardLogService.logReward(
        rewardType: rewardType,
        rewardAmount: rewardAmount,
      );
    }

    _rewardedState = result ? AdState.loaded : AdState.failed;
    notifyListeners();
    return result;
  }

  // ── Interstitial Ads ────────────────────────────────────────────

  /// Incrémente le compteur après une partie terminée.
  /// Affiche une interstitial si le compteur atteint la fréquence configurée.
  void onGameCompleted() {
    _gamesSinceLastInterstitial++;
    notifyListeners();
  }

  /// Vérifie si une interstitial doit être affichée.
  bool shouldShowInterstitial({int frequency = 3}) {
    return _gamesSinceLastInterstitial >= frequency;
  }

  /// Affiche une interstitial et réinitialise le compteur UNIQUEMENT si
  /// la pub a réellement été affichée (sinon on réessaiera à la partie
  /// suivante au lieu de perdre la fenêtre — audit P1-8).
  /// No-op si les interstitials sont désactivées côté admin.
  void showInterstitialIfNeeded({int frequency = 3}) {
    if (!_adConfig.interstitialEnabled) return;
    if (!shouldShowInterstitial(frequency: frequency)) return;

    _interstitialState = AdState.loading;
    notifyListeners();

    final shown = _adMobService.showInterstitialAd();
    if (shown) {
      _gamesSinceLastInterstitial = 0;
      _interstitialState = AdState.loaded;
    } else {
      // Pas prête : on recharge et on garde le compteur intact.
      _adMobService.preloadInterstitialAd();
      _interstitialState = AdState.failed;
    }
    notifyListeners();
  }

  /// Réinitialise le compteur d'interstitials.
  void resetInterstitialCounter() {
    _gamesSinceLastInterstitial = 0;
    notifyListeners();
  }

  // ── Nettoyage ───────────────────────────────────────────────────

  @override
  void dispose() {
    // NE PAS appeler _adMobService.dispose() : AdMobService est un
    // singleton partagé, le libérer ici rendrait toutes les pubs muettes
    // jusqu'au redémarrage de l'app (audit P1-9).
    _rewardedState = AdState.disposed;
    _interstitialState = AdState.disposed;
    super.dispose();
  }
}
