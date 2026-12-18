/// Type de récompense.
enum RewardType { xp, coins, badge, title, skin }

/// Modèle représentant une récompense de tournoi.
class TournamentRewardModel {
  final String id;
  final String tournamentId;
  final int rank; // Position (1, 2, 3, etc.)
  final RewardType type;
  final int value; // Montant (XP, Coins) ou ID du badge
  final String? label;
  final String? description;
  final String? iconUrl;

  const TournamentRewardModel({
    required this.id,
    required this.tournamentId,
    required this.rank,
    required this.type,
    required this.value,
    this.label,
    this.description,
    this.iconUrl,
  });

  TournamentRewardModel copyWith({
    String? id,
    String? tournamentId,
    int? rank,
    RewardType? type,
    int? value,
    String? label,
    String? description,
    String? iconUrl,
  }) {
    return TournamentRewardModel(
      id: id ?? this.id,
      tournamentId: tournamentId ?? this.tournamentId,
      rank: rank ?? this.rank,
      type: type ?? this.type,
      value: value ?? this.value,
      label: label ?? this.label,
      description: description ?? this.description,
      iconUrl: iconUrl ?? this.iconUrl,
    );
  }

  factory TournamentRewardModel.fromMap(Map<String, dynamic> map) {
    return TournamentRewardModel(
      id: map['id'] as String,
      tournamentId: map['tournamentId'] as String,
      rank: map['rank'] as int,
      type: RewardType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => RewardType.xp,
      ),
      value: map['value'] as int,
      label: map['label'] as String?,
      description: map['description'] as String?,
      iconUrl: map['iconUrl'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'tournamentId': tournamentId,
      'rank': rank,
      'type': type.name,
      'value': value,
      'label': label,
      'description': description,
      'iconUrl': iconUrl,
    };
  }
}
