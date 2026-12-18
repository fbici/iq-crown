import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../features/splash/screens/splash_screen.dart';
import '../features/auth/screens/first_launch_screen.dart';
import '../features/auth/screens/first_launch_confirm_screen.dart';
import '../features/auth/screens/account_screen.dart';
import '../features/auth/screens/email_verification_screen.dart';
import '../features/home/screens/home_screen.dart';
import '../features/home/screens/main_scaffold.dart';
import '../features/quiz/screens/quiz_screen.dart';
import '../features/millionaire/screens/millionaire_screen.dart';
import '../features/leaderboard/screens/leaderboard_screen.dart';
import '../features/profile/screens/profile_screen.dart';
import '../features/settings/screens/settings_screen.dart';
import '../features/achievements/screens/achievements_screen.dart';
import '../features/daily_challenge/screens/daily_challenge_screen.dart';
import '../features/categories/screens/category_selection_screen.dart';
import '../features/design_system/screens/design_system_screen.dart';
import '../features/analytics/screens/debug_analytics_screen.dart';
import '../features/continental/screens/continent_selection_screen.dart';
import '../features/continental/screens/country_selection_screen.dart';
import '../features/continental/screens/continental_category_screen.dart';
import '../features/continental/screens/continental_quiz_screen.dart';
import '../features/settings/screens/about_screen.dart';
import '../features/settings/screens/creator_screen.dart';
import '../features/settings/screens/privacy_policy_screen.dart';
import '../features/settings/screens/terms_of_use_screen.dart';
import '../features/settings/screens/contact_screen.dart';
import '../features/tournaments/screens/tournament_screen.dart';
import '../features/shop/screens/shop_screen.dart';
import '../features/shop/screens/my_assets_screen.dart';
import '../features/notifications/screens/notifications_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorKey = GlobalKey<NavigatorState>();

final goRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/splash',
  routes: [
    GoRoute(
      path: '/splash',
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: '/first-launch',
      builder: (context, state) => const FirstLaunchScreen(),
    ),
    GoRoute(
      path: '/first-launch/confirm',
      builder: (context, state) {
        final name = state.uri.queryParameters['name'] ?? 'Joueur';
        return FirstLaunchConfirmScreen(name: name);
      },
    ),
    ShellRoute(
      navigatorKey: _shellNavigatorKey,
      builder: (context, state, child) => MainScaffold(child: child),
      routes: [
        GoRoute(
          path: '/home',
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: HomeScreen()),
        ),
        GoRoute(
          path: '/leaderboard',
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: LeaderboardScreen()),
        ),
        GoRoute(
          path: '/profile',
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: ProfileScreen()),
        ),
        GoRoute(
          path: '/settings',
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: SettingsScreen()),
        ),
        // Pages légales dans le Shell : la barre de navigation basse
        // reste visible et fonctionne (Accueil / Profil / etc.).
        GoRoute(
          path: '/about',
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: AboutScreen()),
        ),
        GoRoute(
          path: '/creator',
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: CreatorScreen()),
        ),
        GoRoute(
          path: '/privacy',
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: PrivacyPolicyScreen()),
        ),
        GoRoute(
          path: '/terms',
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: TermsOfUseScreen()),
        ),
        GoRoute(
          path: '/contact',
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: ContactScreen()),
        ),
      ],
    ),
    GoRoute(
      path: '/quiz',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) {
        final category = state.uri.queryParameters['category'] ?? '';
        return QuizScreen(category: category);
      },
    ),
    GoRoute(
      path: '/millionaire',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const MillionaireScreen(),
    ),
    GoRoute(
      path: '/achievements',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const AchievementsScreen(),
    ),
    GoRoute(
      path: '/daily-challenge',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const DailyChallengeScreen(),
    ),
    GoRoute(
      path: '/categories',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const CategorySelectionScreen(),
    ),
    // Routes debug : masquées des builds release (Play Store).
    if (kDebugMode) ...[
      GoRoute(
        path: '/design-system',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const DesignSystemScreen(),
      ),
      GoRoute(
        path: '/analytics-debug',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const DebugAnalyticsScreen(),
      ),
    ],
    GoRoute(
      path: '/account',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const AccountScreen(),
    ),
    GoRoute(
      path: '/verify-email',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const EmailVerificationScreen(),
    ),
    GoRoute(
      path: '/tournaments',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const TournamentScreen(),
    ),
    GoRoute(
      path: '/shop',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const ShopScreen(),
    ),
    GoRoute(
      path: '/my-assets',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const MyAssetsScreen(),
    ),
    // ═══ MODE CONTINENTAL ═══
    GoRoute(
      path: '/continental',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const ContinentSelectionScreen(),
    ),
    GoRoute(
      path: '/continental/countries',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) {
        final continent = state.uri.queryParameters['continent'] ?? 'africa';
        return CountrySelectionScreen(continentId: continent);
      },
    ),
    GoRoute(
      path: '/continental/categories',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) {
        final continent = state.uri.queryParameters['continent'] ?? 'africa';
        final country = state.uri.queryParameters['country'] ?? '';
        return ContinentalCategoryScreen(continentId: continent, countryId: country);
      },
    ),
    GoRoute(
      path: '/continental/quiz',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) {
        final continent = state.uri.queryParameters['continent'] ?? 'africa';
        final country = state.uri.queryParameters['country'] ?? '';
        final category = state.uri.queryParameters['category'] ?? '';
        return ContinentalQuizScreen(
          continentId: continent,
          countryId: country,
          category: category,
        );
      },
    ),
    // ═══ NOTIFICATIONS ═══
    GoRoute(
      path: '/notifications',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const NotificationsScreen(),
    ),
  ],
);
