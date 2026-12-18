import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import '../firebase_options.dart';

/// Script pour créer des tournois d'exemple dans Firestore.
///
/// Usage: flutter run lib/scripts/import_tournaments.dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  debugPrint('🏆 Import des tournois d\'exemple...');
  await TournamentImportService().importAll();
  debugPrint('✅ Import terminé !');
}

class TournamentImportService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> importAll() async {
    await _importSeasons();
    await _importTournaments();
  }

  Future<void> _importSeasons() async {
    debugPrint('Import des saisons...');
    final now = DateTime.now();

    final seasons = [
      {
        'id': 'season_1',
        'name': 'Saison 1 — Lancement',
        'description': 'Première saison officielle d\'IQ Crown',
        'startDate': now.toIso8601String(),
        'endDate': now.add(const Duration(days: 90)).toIso8601String(),
        'state': 'active',
        'seasonNumber': 1,
        'themeColor': '#00D4FF',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
    ];

    for (final season in seasons) {
      await _firestore.collection('seasons').doc(season['id'] as String).set(season);
    }
    debugPrint('✔ ${seasons.length} saison(s) créée(s)');
  }

  Future<void> _importTournaments() async {
    debugPrint('Import des tournois...');
    final now = DateTime.now();

    final tournaments = [
      // Tournoi actif
      {
        'id': 'tournament_weekly_quiz',
        'name': 'Quiz Hebdomadaire',
        'description': 'Affrontez les meilleurs joueurs chaque semaine',
        'startDate': now.toIso8601String(),
        'endDate': now.add(const Duration(days: 7)).toIso8601String(),
        'color': 4283215591, // 0xFF00D4FF
        'iconCodePoint': 58132, // Icons.emoji_events
        'state': 'active',
        'allowedModes': ['quiz', 'continental'],
        'allowedCategories': [],
        'allowedLanguages': [],
        'allowedLeagues': [],
        'maxParticipants': 100,
        'currentParticipants': 0,
        'seasonId': 'season_1',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      // Tournoi Millionnaire
      {
        'id': 'tournament_millionaire',
        'name': 'Défi Millionnaire',
        'description': 'Devenez le premier millionnaire d\'IQ Crown',
        'startDate': now.toIso8601String(),
        'endDate': now.add(const Duration(days: 3)).toIso8601String(),
        'color': 4294967040, // 0xFFFFD700
        'iconCodePoint': 59533, // Icons.attach_money
        'state': 'active',
        'allowedModes': ['millionaire'],
        'allowedCategories': [],
        'allowedLanguages': [],
        'allowedLeagues': [],
        'maxParticipants': 50,
        'currentParticipants': 0,
        'seasonId': 'season_1',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      // Tournoi Continental
      {
        'id': 'tournament_continental',
        'name': 'Voyage Continental',
        'description': 'Découvrez le monde en quiz',
        'startDate': now.add(const Duration(days: 1)).toIso8601String(),
        'endDate': now.add(const Duration(days: 14)).toIso8601String(),
        'color': 4283774464, // 0xFF00ACC1
        'iconCodePoint': 59875, // Icons.public
        'state': 'upcoming',
        'allowedModes': ['continental'],
        'allowedCategories': [],
        'allowedLanguages': [],
        'allowedLeagues': [],
        'maxParticipants': null,
        'currentParticipants': 0,
        'seasonId': 'season_1',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      // Tournoi Terminé (exemple)
      {
        'id': 'tournament_past',
        'name': 'Tournoi de Lancement',
        'description': 'Premier tournoi officiel d\'IQ Crown',
        'startDate': now.subtract(const Duration(days: 14)).toIso8601String(),
        'endDate': now.subtract(const Duration(days: 7)).toIso8601String(),
        'color': 4294944992, // 0xFFAAAAAA
        'iconCodePoint': 58132, // Icons.emoji_events
        'state': 'finished',
        'allowedModes': ['quiz'],
        'allowedCategories': [],
        'allowedLanguages': [],
        'allowedLeagues': [],
        'maxParticipants': 200,
        'currentParticipants': 156,
        'seasonId': 'season_1',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
    ];

    for (final tournament in tournaments) {
      await _firestore.collection('tournaments').doc(tournament['id'] as String).set(tournament);
    }
    debugPrint('✔ ${tournaments.length} tournoi(s) créé(s)');
  }
}
