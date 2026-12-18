import 'dart:async';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Service de Crashlytics pour IQ Crown.
/// Capture les erreurs Flutter et async.
class CrashlyticsService {
  static final CrashlyticsService _instance = CrashlyticsService._internal();
  factory CrashlyticsService() => _instance;
  CrashlyticsService._internal();

  final FirebaseCrashlytics _crashlytics = FirebaseCrashlytics.instance;

  FirebaseCrashlytics get crashlytics => _crashlytics;

  /// Initialise le Crashlytics avec les handlers d'erreurs.
  void initialize() {
    // Capturer les erreurs Flutter
    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);
      _crashlytics.recordFlutterError(details);
    };

    // Capturer les erreurs async non capturées
    PlatformDispatcher.instance.onError = (error, stack) {
      _crashlytics.recordError(error, stack, fatal: true);
      return true;
    };

    // Capturer les erreurs dans les zones
    runZonedGuarded(() {}, (error, stackTrace) {
      _crashlytics.recordError(error, stackTrace, fatal: true);
    });
  }

  /// Enregistre une erreur non fatale.
  Future<void> recordError(dynamic exception, StackTrace stack, {
    String? reason,
    bool? fatal,
  }) async {
    debugPrint('Crashlytics: Error recorded - $exception');
    await _crashlytics.recordError(
      exception,
      stack,
      reason: reason,
      fatal: fatal ?? false,
    );
  }

  /// Enregistre un message personnalisé.
  void log(String message) {
    debugPrint('Crashlytics: $message');
    _crashlytics.log(message);
  }

  /// Définit l'utilisateur connecté.
  Future<void> setUserIdentifier(String userId) async {
    await _crashlytics.setUserIdentifier(userId);
  }

  /// Définit une clé personnalisée.
  Future<void> setCustomKey(String key, dynamic value) async {
    await _crashlytics.setCustomKey(key, value);
  }

  /// Enregistre une erreur Firestore.
  Future<void> recordFirestoreError(String operation, dynamic error, StackTrace stack) async {
    await recordError(
      error,
      stack,
      reason: 'Firestore operation failed: $operation',
    );
  }

  /// Enregistre une erreur d'authentification.
  Future<void> recordAuthError(String operation, dynamic error, StackTrace stack) async {
    await recordError(
      error,
      stack,
      reason: 'Auth operation failed: $operation',
    );
  }

  /// Test Crashlytics (uniquement en debug).
  void testCrash() {
    if (kDebugMode) {
      _crashlytics.crash();
    }
  }
}
