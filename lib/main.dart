import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'core/services/storage_service.dart';
import 'core/services/hive_cache_service.dart';
import 'core/services/analytics_service.dart';
import 'core/services/crashlytics_service.dart';
import 'core/services/sound_service.dart';
import 'core/services/push_notification_service.dart';
import 'features/auth/providers/user_provider.dart';
import 'features/auth/providers/firebase_auth_provider.dart';
import 'features/notifications/providers/notification_provider.dart';
import 'firebase_options.dart';
import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase init error: $e');
    try { CrashlyticsService().recordError(e, StackTrace.current, reason: 'firebase_init'); } catch (_) {}
  }

  try {
    CrashlyticsService().initialize();
    AnalyticsService().logAppOpen();
  } catch (e) {
    debugPrint('Services init error: $e');
  }

  // Initialisations locales indépendantes en parallèle (gain de ~temps
  // de démarrage : Hive, SharedPreferences et le player audio sont
  // prêts simultanément avant le premier frame).
  await Future.wait([
    HiveCacheService().init().catchError((e) {
      debugPrint('Hive init error: $e');
      try { CrashlyticsService().recordError(e, StackTrace.current, reason: 'hive_init'); } catch (_) {}
    }),
    StorageService().init().catchError((e) {
      debugPrint('Storage init error: $e');
      try { CrashlyticsService().recordError(e, StackTrace.current, reason: 'storage_init'); } catch (_) {}
    }),
    SoundService().initialize().catchError((e) {
      debugPrint('SoundService init error: $e');
    }),
  ]);

  // Notifications push : NON bloquant (permission système + réseau).
  // Exécuté après le premier frame pour ne pas retarder l'affichage.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    PushNotificationService().initialize().catchError((e) {
      debugPrint('PushNotificationService init error: $e');
    });
  });

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => FirebaseAuthProvider()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
      ],
      child: const IQArenaApp(),
    ),
  );
}
