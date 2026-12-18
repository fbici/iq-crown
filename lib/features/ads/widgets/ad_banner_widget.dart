import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:provider/provider.dart';
import '../../../core/services/ads/admob_service.dart';
import '../../../core/services/analytics_service.dart';
import '../../../core/services/crashlytics_service.dart';
import '../providers/ad_config_provider.dart';

/// Widget de bannière AdMob réutilisable.
///
/// Affiche une bannière en bas d'écran sur les pages :
/// - Profil
/// - Paramètres
/// - Succès
/// - Classement
///
/// Ne JAMAIS afficher pendant une partie de quiz.
/// Masquée automatiquement si l'admin désactive les banners
/// (game_config/ads : bannerEnabled ou adsEnabled = false).
class AdBannerWidget extends StatefulWidget {
  /// Largeur de la bannière. Par défaut: taille optimale du device.
  final AdSize? adSize;

  const AdBannerWidget({super.key, this.adSize});

  @override
  State<AdBannerWidget> createState() => _AdBannerWidgetState();
}

class _AdBannerWidgetState extends State<AdBannerWidget> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadAd();
  }

  void _loadAd() {
    if (_isLoading || _bannerAd != null) return;
    _isLoading = true;
    final adUnitId = AdMobService().bannerAdUnitId;

    _bannerAd = BannerAd(
      adUnitId: adUnitId,
      size: widget.adSize ?? AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          _isLoading = false;
          if (mounted) setState(() => _isLoaded = true);
          _logEvent('banner_loaded');
        },
        onAdFailedToLoad: (ad, error) {
          _isLoading = false;
          ad.dispose();
          _bannerAd = null;
          _logEvent('banner_failed');
          _logError('banner_load_failed', error.message);
        },
        onAdOpened: (ad) {
          _logEvent('banner_opened');
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Toggle admin: si les banners sont coupées, on n'affiche rien.
    final bannerEnabled = context.watch<AdConfigProvider>().bannerEnabled;
    if (!bannerEnabled) {
      return const SizedBox.shrink();
    }

    if (!_isLoaded || _bannerAd == null) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      width: _bannerAd!.size.width.toDouble(),
      height: _bannerAd!.size.height.toDouble(),
      child: AdWidget(ad: _bannerAd!),
    );
  }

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
