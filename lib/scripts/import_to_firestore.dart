import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import '../firebase_options.dart';
import '../repositories/firebase/import_service.dart';
import '../core/services/hive_cache_service.dart';

/// Script d'import complet des données vers Firestore.
///
/// Utilisation:
///   flutter run lib/scripts/import_to_firestore.dart -d <device_id>
///
/// Importe: catégories, questions, GameConfig, versions,
///          annonces et structure événements.
class FirestoreImporter {
  Future<void> run() async {
    WidgetsFlutterBinding.ensureInitialized();
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    await HiveCacheService().init();

    debugPrint('╔═══════════════════════════════════════════════╗');
    debugPrint('║   IMPORT COMPLET VERS FIRESTORE              ║');
    debugPrint('╚═══════════════════════════════════════════════╝');
    debugPrint('');

    final service = ImportService();
    await service.importAll();
  }
}

Future<void> main() async {
  await FirestoreImporter().run();
}
