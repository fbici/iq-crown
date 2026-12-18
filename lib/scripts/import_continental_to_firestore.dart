import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../firebase_options.dart';
import '../models/continent_model.dart';
import '../models/country_model.dart';
import '../models/question_model.dart';
import '../data/continental/continental_questions.dart';

const int _batchLimit = 500;

/// Script d'import des données Continentales vers Firestore.
///
/// Usage: flutter run lib/scripts/import_continental_to_firestore.dart -d <device_id>
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await Hive.initFlutter();

  debugPrint('🌐 Import Mode Continental vers Firestore...');
  await ContinentalImportService().importAll();
  debugPrint('✅ Import terminé !');
}

class ContinentalImportReport {
  int continentsCreated = 0;
  int continentsUpdated = 0;
  int countriesCreated = 0;
  int countriesUpdated = 0;
  int questionsCreated = 0;
  int questionsUpdated = 0;
  int errors = 0;

  void printReport() {
    debugPrint('');
    debugPrint('═══════════════════════════════════════════════');
    debugPrint('     RAPPORT IMPORT CONTINENTAL');
    debugPrint('═══════════════════════════════════════════════');
    debugPrint('');
    debugPrint('Continents :');
    debugPrint('  Créés : $continentsCreated');
    debugPrint('  Mis à jour : $continentsUpdated');
    debugPrint('');
    debugPrint('Pays :');
    debugPrint('  Créés : $countriesCreated');
    debugPrint('  Mis à jour : $countriesUpdated');
    debugPrint('');
    debugPrint('Questions :');
    debugPrint('  Créées : $questionsCreated');
    debugPrint('  Mises à jour : $questionsUpdated');
    debugPrint('');
    debugPrint('Erreurs : $errors');
    debugPrint('═══════════════════════════════════════════════');
  }
}

class ContinentalImportService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference get _continentsCollection =>
      _firestore.collection('continents');
  CollectionReference get _countriesCollection =>
      _firestore.collection('countries');
  CollectionReference get _questionsCollection =>
      _firestore.collection('questions');

  Future<void> importAll() async {
    final report = ContinentalImportReport();

    await _importContinents(report);
    await _importCountries(report);
    await _importQuestions(report);

    report.printReport();
  }

  Future<void> _importContinents(ContinentalImportReport report) async {
    debugPrint('Import des continents...');
    final allContinents = ContinentModel.allContinents;

    for (final continent in allContinents) {
      try {
        final docRef = _continentsCollection.doc(continent.id);
        final doc = await docRef.get();

        final data = continent.toMap();
        data['createdAt'] = FieldValue.serverTimestamp();
        data['updatedAt'] = FieldValue.serverTimestamp();

        if (!doc.exists) {
          await docRef.set(data);
          report.continentsCreated++;
        } else {
          await docRef.set(data, SetOptions(merge: true));
          report.continentsUpdated++;
        }
      } catch (e) {
        report.errors++;
        debugPrint('❌ Erreur continent ${continent.id}: $e');
      }
    }

    debugPrint('✔ ${report.continentsCreated} continents créés, ${report.continentsUpdated} mis à jour');
  }

  Future<void> _importCountries(ContinentalImportReport report) async {
    debugPrint('Import des pays...');
    final allCountries = ContinentalCountries.allCountries;

    for (var i = 0; i < allCountries.length; i += _batchLimit) {
      final end = (i + _batchLimit < allCountries.length)
          ? i + _batchLimit
          : allCountries.length;
      final batch = _firestore.batch();

      for (var j = i; j < end; j++) {
        final country = allCountries[j];
        try {
          final docRef = _countriesCollection.doc(country.id);
          final data = country.toMap();
          data['createdAt'] = FieldValue.serverTimestamp();
          data['updatedAt'] = FieldValue.serverTimestamp();

          final doc = await docRef.get();
          if (!doc.exists) {
            batch.set(docRef, data);
            report.countriesCreated++;
          } else {
            batch.set(docRef, data, SetOptions(merge: true));
            report.countriesUpdated++;
          }
        } catch (e) {
          report.errors++;
          debugPrint('❌ Erreur pays ${country.id}: $e');
        }
      }

      await batch.commit();
    }

    debugPrint('✔ ${report.countriesCreated} pays créés, ${report.countriesUpdated} mis à jour');
  }

  Future<void> _importQuestions(ContinentalImportReport report) async {
    debugPrint('Import des questions continentales...');
    final allQuestions = allContinentalQuestions;
    debugPrint('Total questions à importer: ${allQuestions.length}');

    for (var i = 0; i < allQuestions.length; i += _batchLimit) {
      final end = (i + _batchLimit < allQuestions.length)
          ? i + _batchLimit
          : allQuestions.length;
      final batch = _firestore.batch();

      for (var j = i; j < end; j++) {
        final question = allQuestions[j];
        try {
          final docRef = _questionsCollection.doc(question.id);
          final data = question.toMap();
          data['createdAt'] = FieldValue.serverTimestamp();
          data['updatedAt'] = FieldValue.serverTimestamp();

          final doc = await docRef.get();
          if (!doc.exists) {
            batch.set(docRef, data);
            report.questionsCreated++;
          } else {
            batch.set(docRef, data, SetOptions(merge: true));
            report.questionsUpdated++;
          }
        } catch (e) {
          report.errors++;
          debugPrint('❌ Erreur question: $e');
        }
      }

      await batch.commit();
      debugPrint('  Batch ${(i ~/ _batchLimit) + 1} importé (${end - i} questions)');
    }

    debugPrint('✔ ${report.questionsCreated} questions créées, ${report.questionsUpdated} mises à jour');
  }
}
