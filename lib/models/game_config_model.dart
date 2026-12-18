import 'package:cloud_firestore/cloud_firestore.dart';

class GameConfigModel {
  final bool maintenance;
  final bool adsEnabled;
  final bool quizEnabled;
  final bool millionaireEnabled;
  final bool dailyChallengeEnabled;
  final int dailyRewardXp;
  final int dailyRewardCoins;
  final String minimumVersion;
  final String latestVersion;
  final bool forceUpdate;
  final DateTime? updatedAt;

  const GameConfigModel({
    this.maintenance = false,
    this.adsEnabled = true,
    this.quizEnabled = true,
    this.millionaireEnabled = true,
    this.dailyChallengeEnabled = true,
    this.dailyRewardXp = 100,
    this.dailyRewardCoins = 50,
    this.minimumVersion = '1.0.0',
    this.latestVersion = '1.0.0',
    this.forceUpdate = false,
    this.updatedAt,
  });

  factory GameConfigModel.fromMap(Map<String, dynamic> map) {
    return GameConfigModel(
      maintenance: map['maintenance'] as bool? ?? false,
      adsEnabled: map['adsEnabled'] as bool? ?? true,
      quizEnabled: map['quizEnabled'] as bool? ?? true,
      millionaireEnabled: map['millionaireEnabled'] as bool? ?? true,
      dailyChallengeEnabled: map['dailyChallengeEnabled'] as bool? ?? true,
      dailyRewardXp: map['dailyRewardXp'] as int? ?? 100,
      dailyRewardCoins: map['dailyRewardCoins'] as int? ?? 50,
      minimumVersion: map['minimumVersion'] as String? ?? '1.0.0',
      latestVersion: map['latestVersion'] as String? ?? '1.0.0',
      forceUpdate: map['forceUpdate'] as bool? ?? false,
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'maintenance': maintenance,
      'adsEnabled': adsEnabled,
      'quizEnabled': quizEnabled,
      'millionaireEnabled': millionaireEnabled,
      'dailyChallengeEnabled': dailyChallengeEnabled,
      'dailyRewardXp': dailyRewardXp,
      'dailyRewardCoins': dailyRewardCoins,
      'minimumVersion': minimumVersion,
      'latestVersion': latestVersion,
      'forceUpdate': forceUpdate,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  GameConfigModel copyWith({
    bool? maintenance,
    bool? adsEnabled,
    bool? quizEnabled,
    bool? millionaireEnabled,
    bool? dailyChallengeEnabled,
    int? dailyRewardXp,
    int? dailyRewardCoins,
    String? minimumVersion,
    String? latestVersion,
    bool? forceUpdate,
  }) {
    return GameConfigModel(
      maintenance: maintenance ?? this.maintenance,
      adsEnabled: adsEnabled ?? this.adsEnabled,
      quizEnabled: quizEnabled ?? this.quizEnabled,
      millionaireEnabled: millionaireEnabled ?? this.millionaireEnabled,
      dailyChallengeEnabled: dailyChallengeEnabled ?? this.dailyChallengeEnabled,
      dailyRewardXp: dailyRewardXp ?? this.dailyRewardXp,
      dailyRewardCoins: dailyRewardCoins ?? this.dailyRewardCoins,
      minimumVersion: minimumVersion ?? this.minimumVersion,
      latestVersion: latestVersion ?? this.latestVersion,
      forceUpdate: forceUpdate ?? this.forceUpdate,
      updatedAt: DateTime.now(),
    );
  }
}
