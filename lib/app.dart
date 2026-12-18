import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'core/themes/app_theme.dart';
import 'core/services/sound_service.dart';
import 'core/localization/app_localization.dart';
import 'features/auth/providers/user_provider.dart';
import 'features/auth/providers/firebase_auth_provider.dart';
import 'features/quiz/providers/quiz_provider.dart';
import 'features/achievements/providers/achievement_provider.dart';
import 'features/daily_challenge/providers/daily_challenge_provider.dart';
import 'features/leaderboard/providers/leaderboard_provider.dart';
import 'features/home/providers/game_config_provider.dart';
import 'features/home/providers/event_provider.dart';
import 'features/home/providers/announcement_provider.dart';
import 'features/home/providers/version_provider.dart';
import 'features/settings/providers/settings_provider.dart';
import 'features/ads/providers/ads_provider.dart';
import 'features/ads/providers/ad_config_provider.dart';
import 'features/tournaments/providers/tournament_provider.dart';
import 'features/shop/providers/shop_provider.dart';
import 'repositories/question_repository.dart';
import 'repositories/category_repository.dart';
import 'routes/app_router.dart';

class IQArenaApp extends StatelessWidget {
  const IQArenaApp({super.key});

  @override
  Widget build(BuildContext context) {
    final questionRepo = FirestoreQuestionRepository();
    final categoryRepo = FirestoreCategoryRepository(
      questionRepository: questionRepo,
    );

    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(
          value: context.read<UserProvider>(),
        ),
        ChangeNotifierProvider.value(
          value: context.read<FirebaseAuthProvider>(),
        ),
        Provider<QuestionRepository>.value(value: questionRepo),
        Provider<CategoryRepository>.value(value: categoryRepo),
        Provider<SoundService>.value(value: SoundService()),
        ChangeNotifierProvider(create: (_) => QuizProvider(repository: questionRepo)),
        ChangeNotifierProvider(
          create: (_) => AchievementProvider(
            userProvider: context.read<UserProvider>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => DailyChallengeProvider(
            userProvider: context.read<UserProvider>(),
            repository: questionRepo,
          ),
        ),
        ChangeNotifierProvider(create: (_) => LeaderboardProvider()),
        ChangeNotifierProvider(create: (_) => GameConfigProvider()),
        ChangeNotifierProvider(create: (_) => EventProvider()),
        ChangeNotifierProvider(create: (_) => AnnouncementProvider()),
        ChangeNotifierProvider(create: (_) => VersionProvider()),
        ChangeNotifierProvider(create: (_) => SettingsProvider()..initialize()),
        ChangeNotifierProvider(create: (_) => AdConfigProvider()..initialize()),
        ChangeNotifierProvider(
          create: (ctx) => AdsProvider(
            adConfig: ctx.read<AdConfigProvider>(),
          )..initialize(),
        ),
        ChangeNotifierProvider(create: (_) => TournamentProvider()),
        ChangeNotifierProvider(create: (_) => ShopProvider()..initialize()),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, settings, _) {
          return MaterialApp.router(
            title: 'IQ Crown',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.darkTheme,
            locale: settings.locale,
            supportedLocales: AppLocalization.supportedLocales,
            localizationsDelegates: const [
              AppLocalization.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            routerConfig: goRouter,
          );
        },
      ),
    );
  }
}
