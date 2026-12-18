import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../firebase_options.dart';
import '../models/question_model.dart';
import '../data/mock_questions.dart';
import '../data/questions/football_questions.dart';
import '../data/questions/basketball_questions.dart';
import '../data/questions/cinema_questions.dart';
import '../data/questions/tv_series_questions.dart';
import '../data/questions/music_questions.dart';
import '../data/questions/animals_questions.dart';
import '../data/questions/nature_questions.dart';
import '../data/questions/space_questions.dart';
import '../data/questions/math_questions.dart';
import '../data/questions/languages_questions.dart';
import '../data/questions/video_games_questions.dart';
import '../data/questions/technology_questions.dart';
import '../data/questions/business_questions.dart';
import '../data/questions/medicine_questions.dart';
import '../data/questions/art_questions.dart';

/// Import CIBLÉ des questions de base vers Firestore.
///
/// Crée uniquement les documents manquants (les questions existantes
/// sont inchangées — préserve les éventuelles édits admin). Met ensuite
/// à jour le champ questionCount des 20 catégories de base.
///
/// Utilisation:
///   flutter run -t lib/scripts/import_new_questions.dart -d <device_id>
class NewQuestionsImporter {
  static const int _batchLimit = 500;

  List<QuestionModel> _baseQuestions() {
    return [
      ...mockQuestions,
      ...footballQuestions,
      ...basketballQuestions,
      ...cinemaQuestions,
      ...tvSeriesQuestions,
      ...musicQuestions,
      ...animalsQuestions,
      ...natureQuestions,
      ...spaceQuestions,
      ...mathQuestions,
      ...languagesQuestions,
      ...videoGamesQuestions,
      ...technologyQuestions,
      ...businessQuestions,
      ...medicineQuestions,
      ...artQuestions,
    ];
  }

  Future<void> run() async {
    WidgetsFlutterBinding.ensureInitialized();
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    final firestore = FirebaseFirestore.instance;
    final questions = firestore.collection('questions');
    final all = _baseQuestions();

    debugPrint('╔═══════════════════════════════════════════════╗');
    debugPrint('║   IMPORT CIBLÉ — QUESTIONS DE BASE           ║');
    debugPrint('╚═══════════════════════════════════════════════╝');
    debugPrint('Questions de base en mémoire : ${all.length}');

    int created = 0;
    int skipped = 0;
    int errors = 0;

    for (var i = 0; i < all.length; i += _batchLimit) {
      final end = (i + _batchLimit < all.length)
          ? i + _batchLimit
          : all.length;
      final batch = firestore.batch();

      for (var j = i; j < end; j++) {
        final q = all[j];
        final docRef = questions.doc(q.id);
        try {
          final doc = await docRef.get();
          if (doc.exists) {
            skipped++;
            continue;
          }
          batch.set(docRef, {
            'id': q.id,
            'category': q.category,
            'text': q.text,
            'options': q.options,
            'correctIndex': q.correctIndex,
            'explanation': q.explanation,
            'difficulty': q.difficulty,
            'timeLimitSeconds': q.timeLimitSeconds,
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
          created++;
        } catch (e) {
          errors++;
          debugPrint('ERREUR ${q.id}: $e');
        }
      }

      await batch.commit();
    }

    debugPrint('✔ Créées : $created — déjà présentes : $skipped — erreurs : $errors');

    // Mise à jour des compteurs des catégories de base
    final counts = <String, int>{};
    for (final q in all) {
      counts[q.category] = (counts[q.category] ?? 0) + 1;
    }

    final categories = firestore.collection('categories');
    int countUpdated = 0;
    for (final entry in counts.entries) {
      try {
        await categories.doc(entry.key).set(
          {'questionCount': entry.value, 'updatedAt': FieldValue.serverTimestamp()},
          SetOptions(merge: true),
        );
        countUpdated++;
      } catch (e) {
        debugPrint('ERREUR catégorie ${entry.key}: $e');
      }
    }
    debugPrint('✔ Compteurs mis à jour : $countUpdated catégories');
    debugPrint('Import terminé.');
  }
}

Future<void> main() async {
  await NewQuestionsImporter().run();
}
