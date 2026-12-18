import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../analytics_service.dart';
import '../crashlytics_service.dart';

/// Service central pour la gestion des publicités Google AdMob.
///
/// Gère l'initialisation, le préchargement et l'affichage des pubs :
/// - Rewarded Ads (récompense vidéo)
/// - Interstitial Ads (écran intermédiaire)
/// - Banner Ads (bannière en bas d'écran)
///
/// Utilise les Test Ads IDs en développement.
class AdMobService {
  // Singleton
  static final AdMobService _instance = AdMobService._internal();
  factory AdMobService() => _instance;
  AdMobService._internal();

  // ── Test Ads IDs (Android) ──────────────────────────────────────
  // TODO: Remplacer par les vrais IDs AdMob avant la mise en production
  static const String _testAdMobAppId = 'ca-app-pub-3940256099942544~3347511713';
  static const String _testRewardedAdUnitId = 'ca-app-pub-3940256099942544/5224354917';
  static const String _testInterstitialAdUnitId = 'ca-app-pub-3940256099942544/1033173712';
  static const String _testBannerAdUnitId = 'ca-app-pub-3940256099942544/6300978111';

  // ── Production Ads IDs ──────────────────────────────────────────
  // TODO: Ajouter les vrais IDs ici
  static const String _prodAdMobAppId = 'ca-app-pub-XXXXXXXXXXXXXXXX~XXXXXXXXXX';
  static const String _prodRewardedAdUnitId = 'ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX';
  static const String _prodInterstitialAdUnitId = 'ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX';
  static const String _prodBannerAdUnitId = 'ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX';

  // ── État ────────────────────────────────────────────────────────
  bool _isInitialized = false;
  RewardedAd? _rewardedAd;
  InterstitialAd? _interstitialAd;
  bool _isRewardedLoading = false;
  bool _isInterstitialLoading = false;

  // ── Getters ─────────────────────────────────────────────────────
  bool get isInitialized => _isInitialized;

  /// Vrai si une rewarded ad est chargé
  /// e et prête à s'afficher.
  bool get isRewardedReady => _rewardedAd != null;

  /// Vrai si une interstitial est chargée et prête à s'afficher.
  bool get isInterstitialReady => _interstitialAd != null;
  RewardedAd? get rewardedAd => _rewardedAd;
  InterstitialAd? get interstitialAd => _interstitialAd;

  // ── IDs dynamiques ──────────────────────────────────────────────
  // Les IDs prod encore en placeholder (XXXX) sont ignorés: on retombe
  // sur les test IDs pour que la release reste fonctionnelle (ads de
  // test, zéro revenu) au lieu de planter au chargement.
  static bool get _prodReady => !_prodAdMobAppId.contains('XXXX');

  String get _appId => kReleaseMode && _prodReady ? _prodAdMobAppId : _testAdMobAppId;
  String get _rewardedUnitId => kReleaseMode && _prodReady ? _prodRewardedAdUnitId : _testRewardedAdUnitId;
  String get _interstitialUnitId => kReleaseMode && _prodReady ? _prodInterstitialAdUnitId : _testInterstitialAdUnitId;
  String get _bannerUnitId => kReleaseMode && _prodReady ? _prodBannerAdUnitId : _testBannerAdUnitId;

  /// Retourne l'unit ID de la bannière pour un widget.
  String get bannerAdUnitId => _bannerUnitId;

  // ── Initialisation ──────────────────────────────────────────────

  /// Initialise le SDK AdMob. À appeler au démarrage de l'app.
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      await MobileAds.instance.initialize();
      _isInitialized = true;
      debugPrint('✔ AdMob initialisé');

      // Précharger les premières pubs
      preloadRewardedAd();
      preloadInterstitialAd();
    } catch (e) {
      debugPrint('❌ Erreur initialisation AdMob: $e');
      _logError('admob_init_failed', e.toString());
    }
  }

  // ── Rewarded Ads ────────────────────────────────────────────────

  /// Précharge une pub rewarded.
  void preloadRewardedAd() {
    if (_isRewardedLoading || _rewardedAd != null) return;
    _isRewardedLoading = true;

    RewardedAd.load(
      adUnitId: _rewardedUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedAd = ad;
          _isRewardedLoading = false;
          _setupRewardedCallbacks(ad);
          _logEvent('rewarded_loaded');
          debugPrint('✔ Rewarded Ad chargée');
        },
        onAdFailedToLoad: (error) {
          _isRewardedLoading = false;
          _logEvent('rewarded_failed');
          _logError('rewarded_load_failed', error.message);
          debugPrint('❌ Rewarded Ad échouée: ${error.message}');
        },
      ),
    );
  }

  void _setupRewardedCallbacks(RewardedAd ad) {
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (ad) {
        _logEvent('rewarded_opened');
      },
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _rewardedAd = null;
        // Recharger après fermeture
        preloadRewardedAd();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _rewardedAd = null;
        _logError('rewarded_show_failed', error.message);
        preloadRewardedAd();
      },
    );
  }

  /// Affiche une pub rewarded et exécute onRewardEarned si la vidéo est terminée.
  ///
  /// Retourne `true` si la pub a été regardée complètement, `false` sinon.
  Future<bool> showRewardedAd({required Function onRewardEarned}) async {
    if (_rewardedAd == null) {
      _logEvent('rewarded_not_ready');
      return false;
    }

    final completer = Completer<bool>();

    _rewardedAd!.show(
      onUserEarnedReward: (ad, reward) {
        _logEvent('rewarded_reward');
        onRewardEarned();
        completer.complete(true);
      },
    );

    // Timeout si la pub ne se ferme pas
    Future.delayed(const Duration(seconds: 30), () {
      if (!completer.isCompleted) {
        completer.complete(false);
      }
    });

    return completer.future;
  }

  // ── Interstitial Ads ────────────────────────────────────────────

  /// Précharge une pub interstitial.
  void preloadInterstitialAd() {
    if (_isInterstitialLoading || _interstitialAd != null) return;
    _isInterstitialLoading = true;

    InterstitialAd.load(
      adUnitId: _interstitialUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _isInterstitialLoading = false;
          _setupInterstitialCallbacks(ad);
          _logEvent('interstitial_loaded');
          debugPrint('✔ Interstitial Ad chargée');
        },
        onAdFailedToLoad: (error) {
          _isInterstitialLoading = false;
          _logEvent('interstitial_failed');
          _logError('interstitial_load_failed', error.message);
          debugPrint('❌ Interstitial Ad échouée: ${error.message}');
        },
      ),
    );
  }

  void _setupInterstitialCallbacks(InterstitialAd ad) {
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (ad) {
        _logEvent('interstitial_opened');
      },
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _interstitialAd = null;
        // Recharger après fermeture
        preloadInterstitialAd();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _interstitialAd = null;
        _logError('interstitial_show_failed', error.message);
        preloadInterstitialAd();
      },
    );
  }

  /// Affiche une pub interstitial si elle est prête.
  /// Retourne `true` si la pub a réellement été affichée.
  bool showInterstitialAd() {
    if (_interstitialAd == null) {
      _logEvent('interstitial_not_ready');
      return false;
    }
    _interstitialAd!.show();
    return true;
  }

  // ── Nettoyage ───────────────────────────────────────────────────

  /// Dispose toutes les pubs en mémoire.
  void dispose() {
    _rewardedAd?.dispose();
    _interstitialAd?.dispose();
    _rewardedAd = null;
    _interstitialAd = null;
  }

  // ── Analytics ───────────────────────────────────────────────────

  void _logEvent(String eventName) {
    try {
      AnalyticsService().logEvent(eventName);
    } catch (_) {}
  }

  void _logError(String tag, String message) {
    try {
      CrashlyticsService().recordError(
        Exception('$tag: $message'),
        StackTrace.empty,
        reason: tag,
      );
    } catch (_) {}
  }
}
