import 'package:flutter/material.dart';
import '../../../models/ad_reward_config.dart';
import '../../../repositories/firebase/ad_config_repository.dart';

/// Provider exposant les configs ads pilotées par l'admin.
/// Lit en temps réel les documents Firestore:
/// - game_config/ads (toggles, fréquence, cooldown)
/// - game_config/ad_rewards (montants de récompenses)
class AdConfigProvider extends ChangeNotifier {
  final AdConfigRepository _repository;

  AdConfigProvider({AdConfigRepository? repository})
      : _repository = repository ?? FirestoreAdConfigRepository();

  AdRewardConfig _rewardConfig = const AdRewardConfig();
  AdConfig _adConfig = const AdConfig();
  bool _initialized = false;

  AdRewardConfig get rewardConfig => _rewardConfig;
  AdConfig get adConfig => _adConfig;
  bool get initialized => _initialized;

  /// Nombre de coins récompensés pour une pub rewarded (applique le multiplicateur).
  int get rewardedCoins {
    final base = _rewardConfig.coinsBonus;
    final multiplier = _adConfig.rewardMultiplier;
    return (base * multiplier).round();
  }

  /// Nombre de XP récompensés pour une pub rewarded.
  int get rewardedXp {
    final base = _rewardConfig.xpBonus;
    final multiplier = _adConfig.rewardMultiplier;
    return (base * multiplier).round();
  }

  /// Fréquence des interstitials (toutes les N parties).
  int get interstitialFrequency => _adConfig.interstitialFrequency;

  /// Cooldown entre deux rewarded ads (en secondes).
  int get rewardedCooldown => _adConfig.rewardedCooldown;

  /// Max de rewarded ads par jour.
  int get maxRewardPerDay => _adConfig.maxRewardPerDay;

  /// Les pubs sont-elles activées globalement ?
  bool get adsEnabled => _adConfig.adsEnabled;

  /// Les rewarded ads sont-elles activées ?
  bool get rewardedEnabled => _adConfig.rewardedEnabled && _adConfig.adsEnabled;

  /// Les interstitials sont-ils activés ?
  bool get interstitialEnabled => _adConfig.interstitialEnabled && _adConfig.adsEnabled;

  /// Les banners sont-ils activés ?
  bool get bannerEnabled => _adConfig.bannerEnabled && _adConfig.adsEnabled;

  /// Initialise et démarre l'écoute temps réel.
  void initialize() {
    if (_initialized) return;
    _initialized = true;

    _repository.adRewardConfigStream().listen(
      (config) {
        _rewardConfig = config;
        notifyListeners();
      },
      onError: (e) {
        debugPrint('[AdConfigProvider] Erreur adRewardConfigStream: $e');
      },
    );

    _repository.adConfigStream().listen(
      (config) {
        _adConfig = config;
        notifyListeners();
      },
      onError: (e) {
        debugPrint('[AdConfigProvider] Erreur adConfigStream: $e');
      },
    );
  }
}
