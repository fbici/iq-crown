import 'package:cloud_firestore/cloud_firestore.dart';

/// Configuration des récompenses publicitaires pilotée par l'admin.
/// Firestore document: game_config/ad_rewards
class AdRewardConfig {
  final int coinsBonus;
  final int xpBonus;
  final int timeBonusSeconds;
  final int jokersBonus;
  final bool chestRewardEnabled;
  final int chestRewardCoins;
  final bool dailyChallengeReroll;

  const AdRewardConfig({
    this.coinsBonus = 50,
    this.xpBonus = 25,
    this.timeBonusSeconds = 0,
    this.jokersBonus = 0,
    this.chestRewardEnabled = false,
    this.chestRewardCoins = 100,
    this.dailyChallengeReroll = false,
  });

  factory AdRewardConfig.fromMap(Map<String, dynamic> map) {
    return AdRewardConfig(
      coinsBonus: map['coinsBonus'] as int? ?? 50,
      xpBonus: map['xpBonus'] as int? ?? 25,
      timeBonusSeconds: map['timeBonusSeconds'] as int? ?? 0,
      jokersBonus: map['jokersBonus'] as int? ?? 0,
      chestRewardEnabled: map['chestRewardEnabled'] as bool? ?? false,
      chestRewardCoins: map['chestRewardCoins'] as int? ?? 100,
      dailyChallengeReroll: map['dailyChallengeReroll'] as bool? ?? false,
    );
  }
}

/// Configuration des pubs pilotée par l'admin.
/// Firestore document: game_config/ads
class AdConfig {
  final bool adsEnabled;
  final bool rewardedEnabled;
  final bool interstitialEnabled;
  final bool bannerEnabled;
  final double rewardMultiplier;
  final int interstitialFrequency;
  final int rewardedCooldown;
  final int bannerRefresh;
  final int maxRewardPerDay;

  const AdConfig({
    this.adsEnabled = true,
    this.rewardedEnabled = true,
    this.interstitialEnabled = true,
    this.bannerEnabled = true,
    this.rewardMultiplier = 1.0,
    this.interstitialFrequency = 3,
    this.rewardedCooldown = 30,
    this.bannerRefresh = 30,
    this.maxRewardPerDay = 10,
  });

  factory AdConfig.fromMap(Map<String, dynamic> map) {
    return AdConfig(
      adsEnabled: map['adsEnabled'] as bool? ?? true,
      rewardedEnabled: map['rewardedEnabled'] as bool? ?? true,
      interstitialEnabled: map['interstitialEnabled'] as bool? ?? true,
      bannerEnabled: map['bannerEnabled'] as bool? ?? true,
      rewardMultiplier: (map['rewardMultiplier'] as num?)?.toDouble() ?? 1.0,
      interstitialFrequency: map['interstitialFrequency'] as int? ?? 3,
      rewardedCooldown: map['rewardedCooldown'] as int? ?? 30,
      bannerRefresh: map['bannerRefresh'] as int? ?? 30,
      maxRewardPerDay: map['maxRewardPerDay'] as int? ?? 10,
    );
  }
}
