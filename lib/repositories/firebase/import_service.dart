import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../models/question_model.dart';

import '../../models/game_config_model.dart';
import '../../models/version_model.dart';
import '../../models/announcement_model.dart';
import '../../models/event_model.dart';
import '../../data/mock_questions.dart';
import '../../data/mock_categories.dart';
import '../../data/questions/football_questions.dart';
import '../../data/questions/basketball_questions.dart';
import '../../data/questions/cinema_questions.dart';
import '../../data/questions/tv_series_questions.dart';
import '../../data/questions/music_questions.dart';
import '../../data/questions/animals_questions.dart';
import '../../data/questions/nature_questions.dart';
import '../../data/questions/space_questions.dart';
import '../../data/questions/math_questions.dart';
import '../../data/questions/languages_questions.dart';
import '../../data/questions/video_games_questions.dart';
import '../../data/questions/technology_questions.dart';
import '../../data/questions/business_questions.dart';
import '../../data/questions/medicine_questions.dart';
import '../../data/questions/art_questions.dart';

const int _batchLimit = 500;

class ImportReport {
  int categoriesCreated = 0;
  int categoriesUpdated = 0;
  int questionsCreated = 0;
  int questionsUpdated = 0;
  int gameConfigCreated = 0;
  int gameConfigUpdated = 0;
  int versionsCreated = 0;
  int versionsUpdated = 0;
  int announcementsCreated = 0;
  int announcementsUpdated = 0;
  int eventsCreated = 0;
  int eventsUpdated = 0;
  int errors = 0;

  int get totalCreated =>
      categoriesCreated +
      questionsCreated +
      gameConfigCreated +
      versionsCreated +
      announcementsCreated +
      eventsCreated;

  int get totalUpdated =>
      categoriesUpdated +
      questionsUpdated +
      gameConfigUpdated +
      versionsUpdated +
      announcementsUpdated +
      eventsUpdated;

  void printReport() {
    debugPrint('');
    debugPrint('═══════════════════════════════════════════════');
    debugPrint('          RAPPORT D\'IMPORT FIRESTORE');
    debugPrint('═══════════════════════════════════════════════');
    debugPrint('');
    debugPrint('Catégories :');
    debugPrint('  Créées : $categoriesCreated');
    debugPrint('  Mises à jour : $categoriesUpdated');
    debugPrint('');
    debugPrint('Questions :');
    debugPrint('  Créées : $questionsCreated');
    debugPrint('  Mises à jour : $questionsUpdated');
    debugPrint('');
    debugPrint('GameConfig :');
    debugPrint('  Créé : $gameConfigCreated');
    debugPrint('  Mis à jour : $gameConfigUpdated');
    debugPrint('');
    debugPrint('Versions :');
    debugPrint('  Créées : $versionsCreated');
    debugPrint('  Mises à jour : $versionsUpdated');
    debugPrint('');
    debugPrint('Annonces :');
    debugPrint('  Créées : $announcementsCreated');
    debugPrint('  Mises à jour : $announcementsUpdated');
    debugPrint('');
    debugPrint('Événements :');
    debugPrint('  Créés : $eventsCreated');
    debugPrint('  Mis à jour : $eventsUpdated');
    debugPrint('');
    debugPrint('───────────────────────────────────────────────');
    debugPrint('Total documents créés : $totalCreated');
    debugPrint('Total documents mis à jour : $totalUpdated');
    debugPrint('Erreurs : $errors');
    debugPrint('═══════════════════════════════════════════════');
    debugPrint('Import terminé.');
  }
}

class ImportService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference get _questionsCollection =>
      _firestore.collection('questions');
  CollectionReference get _categoriesCollection =>
      _firestore.collection('categories');
  DocumentReference get _gameConfigDoc =>
      _firestore.collection('game_config').doc('current');
  CollectionReference get _versionsCollection =>
      _firestore.collection('versions');
  CollectionReference get _announcementsCollection =>
      _firestore.collection('announcements');
  CollectionReference get _eventsCollection =>
      _firestore.collection('events');

  List<QuestionModel> _getAllQuestions() {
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

  Future<ImportReport> importAll() async {
    final report = ImportReport();

    debugPrint('✔ Début de l\'import Firestore...');

    await _importCategories(report);
    await _importQuestions(report);
    await _updateCategoryCounts();
    await _importGameConfig(report);
    await _importVersions(report);
    await _importAnnouncements(report);
    await _importEvents(report);

    report.printReport();
    return report;
  }

  Future<void> _importCategories(ImportReport report) async {
    debugPrint('Import des catégories...');
    final allCategories = mockCategories;

    for (var i = 0; i < allCategories.length; i += _batchLimit) {
      final end = (i + _batchLimit < allCategories.length)
          ? i + _batchLimit
          : allCategories.length;
      final batch = _firestore.batch();

      for (var j = i; j < end; j++) {
        final category = allCategories[j];
        final docRef = _categoriesCollection.doc(category.id);
        final doc = await docRef.get();

        final data = {
          'id': category.id,
          'name': category.name,
          'description': category.description,
          'iconCodePoint': category.icon.codePoint,
          'color': category.color.toARGB32(),
          'isLocked': category.isLocked,
          'updatedAt': FieldValue.serverTimestamp(),
        };

        if (!doc.exists) {
          data['questionCount'] = 0;
          data['createdAt'] = FieldValue.serverTimestamp();
          batch.set(docRef, data);
          report.categoriesCreated++;
        } else {
          batch.set(docRef, data, SetOptions(merge: true));
          report.categoriesUpdated++;
        }
      }

      await batch.commit();
    }

    debugPrint(
        '✔ ${report.categoriesCreated} catégories créées, '
        '${report.categoriesUpdated} mises à jour');
  }

  Future<void> _importQuestions(ImportReport report) async {
    debugPrint('Import des questions...');
    final allQuestions = _getAllQuestions();

    for (var i = 0; i < allQuestions.length; i += _batchLimit) {
      final end = (i + _batchLimit < allQuestions.length)
          ? i + _batchLimit
          : allQuestions.length;
      final batch = _firestore.batch();

      for (var j = i; j < end; j++) {
        final question = allQuestions[j];
        final docRef = _questionsCollection.doc(question.id);
        final doc = await docRef.get();

        final data = {
          'id': question.id,
          'category': question.category,
          'text': question.text,
          'options': question.options,
          'correctIndex': question.correctIndex,
          'explanation': question.explanation,
          'difficulty': question.difficulty,
          'timeLimitSeconds': question.timeLimitSeconds,
          'updatedAt': FieldValue.serverTimestamp(),
        };

        if (!doc.exists) {
          data['createdAt'] = FieldValue.serverTimestamp();
          batch.set(docRef, data);
          report.questionsCreated++;
        } else {
          batch.set(docRef, data, SetOptions(merge: true));
          report.questionsUpdated++;
        }
      }

      await batch.commit();
    }

    debugPrint(
        '✔ ${report.questionsCreated} questions créées, '
        '${report.questionsUpdated} mises à jour');
  }

  Future<void> _updateCategoryCounts() async {
    debugPrint('Mise à jour des compteurs de catégories...');
    final questionsSnapshot = await _firestore.collection('questions').get();
    final categoryCounts = <String, int>{};

    for (final doc in questionsSnapshot.docs) {
      final data = doc.data();
      final category = data['category'] as String? ?? '';
      categoryCounts[category] = (categoryCounts[category] ?? 0) + 1;
    }

    for (var i = 0; i < categoryCounts.entries.length; i += _batchLimit) {
      final entries = categoryCounts.entries.toList();
      final end = (i + _batchLimit < entries.length)
          ? i + _batchLimit
          : entries.length;
      final batch = _firestore.batch();

      for (var j = i; j < end; j++) {
        final entry = entries[j];
        batch.update(
          _firestore.collection('categories').doc(entry.key),
          {'questionCount': entry.value},
        );
      }

      await batch.commit();
    }

    debugPrint('✔ Compteurs mis à jour');
  }

  Future<void> _importGameConfig(ImportReport report) async {
    debugPrint('Import de la configuration...');
    final doc = await _gameConfigDoc.get();

    final data = const GameConfigModel().toMap();
    data['createdAt'] = FieldValue.serverTimestamp();

    if (!doc.exists) {
      await _gameConfigDoc.set(data);
      report.gameConfigCreated++;
      debugPrint('✔ GameConfig créé');
    } else {
      await _gameConfigDoc.set(data, SetOptions(merge: true));
      report.gameConfigUpdated++;
      debugPrint('✔ GameConfig mis à jour');
    }
  }

  Future<void> _importVersions(ImportReport report) async {
    debugPrint('Import des versions...');
    final platforms = {
      'android': const VersionModel(
        latestVersion: '1.0.0',
        minimumVersion: '1.0.0',
        forceUpdate: false,
        releaseNotes: 'Version initiale',
      ),
      'ios': const VersionModel(
        latestVersion: '1.0.0',
        minimumVersion: '1.0.0',
        forceUpdate: false,
        releaseNotes: 'Version initiale',
      ),
      'windows': const VersionModel(
        latestVersion: '1.0.0',
        minimumVersion: '1.0.0',
        forceUpdate: false,
        releaseNotes: 'Version initiale',
      ),
    };

    for (final entry in platforms.entries) {
      final docRef = _versionsCollection.doc(entry.key);
      final doc = await docRef.get();

      final data = entry.value.toMap();
      data['createdAt'] = FieldValue.serverTimestamp();

      if (!doc.exists) {
        await docRef.set(data);
        report.versionsCreated++;
      } else {
        await docRef.set(data, SetOptions(merge: true));
        report.versionsUpdated++;
      }
    }

    debugPrint(
        '✔ ${report.versionsCreated} versions créées, '
        '${report.versionsUpdated} mises à jour');
  }

  Future<void> _importAnnouncements(ImportReport report) async {
    debugPrint('Import des annonces...');
    final now = DateTime.now();
    final welcomeAnnouncement = AnnouncementModel(
      id: 'welcome',
      title: 'Bienvenue sur IQ Crown !',
      message: 'Bienvenue sur IQ Crown ! Testez vos connaissances et défiez vos amis.',
      priority: 10,
      startDate: now,
      endDate: now.add(const Duration(days: 365)),
      enabled: true,
    );

    final docRef = _announcementsCollection.doc('welcome');
    final doc = await docRef.get();

    final data = welcomeAnnouncement.toMap();
    data['createdAt'] = FieldValue.serverTimestamp();

    if (!doc.exists) {
      await docRef.set(data);
      report.announcementsCreated++;
      debugPrint('✔ Annonce de bienvenue créée');
    } else {
      await docRef.set(data, SetOptions(merge: true));
      report.announcementsUpdated++;
      debugPrint('✔ Annonce de bienvenue mise à jour');
    }
  }

  Future<void> _importEvents(ImportReport report) async {
    debugPrint('Création de la structure événements...');
    final now = DateTime.now();
    final initialEvent = EventModel(
      id: 'welcome_event',
      title: 'Bienvenue',
      description: 'Événement de bienvenue IQ Crown',
      startDate: now,
      endDate: now.add(const Duration(days: 365)),
      bonusXp: 0,
      bonusCoins: 0,
      enabled: false,
    );

    final docRef = _eventsCollection.doc('welcome_event');
    final doc = await docRef.get();

    final data = initialEvent.toMap();
    data['createdAt'] = FieldValue.serverTimestamp();

    if (!doc.exists) {
      await docRef.set(data);
      report.eventsCreated++;
      debugPrint('✔ Collection events créée');
    } else {
      await docRef.set(data, SetOptions(merge: true));
      report.eventsUpdated++;
      debugPrint('✔ Collection events déjà existante');
    }
  }
}
