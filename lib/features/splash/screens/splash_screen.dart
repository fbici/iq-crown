import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/localization/app_localization.dart';
import '../../auth/providers/user_provider.dart';
import '../../auth/providers/firebase_auth_provider.dart';
import '../../home/providers/game_config_provider.dart';
import '../../home/providers/version_provider.dart';
import '../../achievements/providers/achievement_provider.dart';
import '../../daily_rewards/widgets/daily_reward_popup.dart';

/// Splash screen cinématique IQ Crown :
/// - fond animé (starfield + nébuleuses or/bleu royal) peint sur mesure
/// - halo pulsant + anneau d'énergie rotatif autour du logo
/// - éclat de particules à l'atterrissage du logo + balayage lumineux
/// - titre "IQ CROWN" lettre par lettre
/// - affichage minimal de 8 secondes
/// - initialisations EN PARALLÈLE pendant l'animation (démarrage rapide)
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  /// Choreographie d'entrée (une seule fois).
  late final AnimationController _intro;

  /// Mouvement ambiant continu (étoiles, rotation, scintillement).
  late final AnimationController _ambient;

  /// Durée minimale d'affichage du splash (8 secondes).
  static const Duration _minDisplay = Duration(seconds: 8);

  /// La durée minimale a déjà été respectée (un retry après le dialog
  /// maintenance ne doit pas re-bloquer 8 secondes).
  bool _minDisplayDone = false;

  @override
  void initState() {
    super.initState();
    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    );
    _ambient = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    );
    _intro.forward();
    _ambient.repeat();
    _initialize();
  }

  /// Exécute toutes les initialisations EN PARALLÈLE pendant que
  /// l'animation joue, puis garantit la durée minimale d'affichage.
  Future<void> _initialize() async {
    final watch = Stopwatch()..start();
    bool mustUpdate = false;
    bool maintenance = false;
    bool blocked = false;
    FirebaseAuthProvider? authProvider;

    try {
      final versionProvider = context.read<VersionProvider>();
      final gameConfigProvider = context.read<GameConfigProvider>();
      final userProvider = context.read<UserProvider>();
      authProvider = context.read<FirebaseAuthProvider>();

      await Future.wait([
        _guard(versionProvider.checkVersion()),
        _guard(gameConfigProvider.loadConfig()),
        _guard(userProvider.initialize()),
        _guard(authProvider.initialize()),
      ]);

      if (!mounted) return;

      // Écoute temps réel: maintenance/features appliquées sans
      // redémarrage (voir GameConfigProvider.startListening).
      gameConfigProvider.startListening();

      // Rejoue les parties dont la validation serveur a échoué lors
      // d'une session précédente (PendingGameQueue) — l'auth est prête.
      userProvider.flushPendingValidations();

      mustUpdate = versionProvider.mustUpdate;
      maintenance = gameConfigProvider.isMaintenance;
      blocked = authProvider.isAccountBlocked;
    } catch (e) {
      debugPrint('Splash init error: $e');
    }

    // Les succès ont besoin de user/auth chargés : lancés maintenant,
    // en chevauchement avec l'attente de durée minimale.
    final achievementsFuture = mounted
        ? _guard(context.read<AchievementProvider>().initialize())
        : Future<void>.value();

    // Durée minimale : l'animation doit se voir entièrement.
    final elapsed = watch.elapsedMilliseconds;
    if (!_minDisplayDone) {
      if (elapsed < _minDisplay.inMilliseconds) {
        await Future.delayed(
          Duration(milliseconds: _minDisplay.inMilliseconds - elapsed),
        );
      }
      _minDisplayDone = true;
    }
    await achievementsFuture;

    if (!mounted) return;

    if (mustUpdate) {
      _showForceUpdateDialog(context.read<VersionProvider>());
      return;
    }
    if (maintenance) {
      _showMaintenanceDialog();
      return;
    }
    if (blocked && authProvider != null) {
      _showAccountBlockedDialog(authProvider);
      return;
    }

    final userProvider = context.read<UserProvider>();
    if (userProvider.isFirstLaunch) {
      context.go('/first-launch');
    } else {
      context.go('/home');
      // Afficher la récompense quotidienne après navigation
      WidgetsBinding.instance.addPostFrameCallback((_) {
        DailyRewardPopup.showIfNeeded(context);
      });
    }
  }

  /// Exécute [future] avec un timeout de 5s sans jamais lever d'erreur.
  Future<void> _guard(Future<void> future) async {
    try {
      await future.timeout(
        const Duration(seconds: 5),
        onTimeout: () {},
      );
    } catch (e) {
      debugPrint('Splash step error: $e');
    }
  }

  void _showForceUpdateDialog(VersionProvider provider) {
    final loc = AppLocalization.of(context);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.backgroundCard,
        title: Text(
          loc.translate('update_required'),
          style: const TextStyle(color: AppColors.white),
        ),
        content: Text(
          loc.translate('update_text').replaceAll('{version}', provider.versionInfo?.latestVersion ?? ''),
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              final url = provider.storeUrl ??
                  'https://play.google.com/store/apps/details?id=com.iqarena.app';
              try {
                await launchUrl(
                  Uri.parse(url),
                  mode: LaunchMode.externalApplication,
                );
              } catch (e) {
                debugPrint('[Splash] Impossible d\'ouvrir le store: $e');
              }
            },
            child: Text(loc.translate('update_button'), style: const TextStyle(color: AppColors.gold)),
          ),
        ],
      ),
    );
  }

  void _showMaintenanceDialog() {
    final loc = AppLocalization.of(context);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.backgroundCard,
        title: Text(
          loc.translate('maintenance_title'),
          style: const TextStyle(color: AppColors.warning),
        ),
        content: Text(
          loc.translate('maintenance_text'),
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              // Retry : sans ça, "OK" fermait le dialog et laissait le
              // joueur bloqué sur le splash (audit P2-11).
              _initialize();
            },
            child: const Text('Réessayer', style: TextStyle(color: AppColors.gold)),
          ),
        ],
      ),
    );
  }

  /// Blocage des comptes suspendus/bannis (statut géré par l'admin).
  /// Non contournable: la seule sortie est la déconnexion (le compte
  /// reste bloqué à la prochaine connexion).
  void _showAccountBlockedDialog(FirebaseAuthProvider authProvider) {
    final isBanned = (authProvider.user?.status ?? 'banned') == 'banned';
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.backgroundCard,
        title: Text(
          isBanned ? 'Compte banni' : 'Compte suspendu',
          style: const TextStyle(color: AppColors.warning),
        ),
        content: Text(
          isBanned
              ? 'Votre compte a été banni par un administrateur. '
                  'Vous ne pouvez plus jouer en ligne.'
              : 'Votre compte est suspendu temporairement. '
                  'Contactez le support pour plus d\u2019informations.',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              await authProvider.signOut();
              if (mounted) {
                // /home est la zone app : sans session, le joueur tombe
                // sur un écran vide (audit P2-12). /first-launch est
                // l'entrée non-authentifiée (onboarding + connexion).
                context.go('/first-launch');
              }
            },
            child: const Text(
              'Se déconnecter',
              style: TextStyle(color: AppColors.gold),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _intro.dispose();
    _ambient.dispose();
    super.dispose();
  }

  // ── Build ────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalization.of(context);
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Fond animé : starfield + nébuleuses.
          AnimatedBuilder(
            animation: _ambient,
            builder: (context, _) => CustomPaint(
              painter: _SplashBackgroundPainter(_ambient.value),
            ),
          ),
          // Contenu centré.
          SafeArea(
            child: AnimatedBuilder(
              animation: Listenable.merge([_intro, _ambient]),
              builder: (context, _) {
                final t = _intro.value;
                final amb = _ambient.value;
                return Column(
                  children: [
                    const Spacer(flex: 3),
                    _buildLogoZone(t, amb),
                    const SizedBox(height: AppSizes.xl),
                    _buildTitle(t),
                    const SizedBox(height: AppSizes.sm),
                    _buildSubtitle(t, loc),
                    const Spacer(flex: 3),
                    _buildLoader(amb),
                    const SizedBox(height: AppSizes.xxl),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ── Logo : halo + anneau + éclat + balayage ─────────────────────

  Widget _buildLogoZone(double t, double amb) {
    final fade = _interval(t, 0.0, 0.35, Curves.easeOut);
    final scale = _interval(t, 0.05, 0.5, Curves.elasticOut);
    final ringDraw = _interval(t, 0.15, 0.55, Curves.easeOut);
    final burst = _interval(t, 0.35, 0.8, Curves.easeOut);

    // Balayage lumineux : répété à chaque cycle ambiant (fenêtre 0.60→0.85).
    double shinePos = -1;
    if (amb > 0.60 && amb < 0.85) {
      shinePos = -0.4 + 1.8 * ((amb - 0.60) / 0.25);
    }

    final pulse = 0.5 + 0.5 * math.sin(amb * math.pi * 2);

    return SizedBox(
      width: 220,
      height: 220,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Anneau d'énergie (deux arcs contrarotatifs).
          Positioned.fill(
            child: CustomPaint(
              painter: _EnergyRingPainter(
                rotation: amb * math.pi * 2,
                drawT: ringDraw,
              ),
            ),
          ),
          // Halo pulsant.
          Opacity(
            opacity: fade * 0.9,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.gold.withValues(alpha: 0.30 + 0.18 * pulse),
                    blurRadius: 32 + 14 * pulse,
                    spreadRadius: 8 + 5 * pulse,
                  ),
                ],
              ),
            ),
          ),
          // Éclat de particules à l'atterrissage.
          Positioned.fill(
            child: CustomPaint(painter: _LogoBurstPainter(burst)),
          ),
          // Logo avec balayage lumineux.
          Opacity(
            opacity: fade,
            child: Transform.scale(
              scale: 0.3 + 0.7 * scale,
              child: ShaderMask(
                shaderCallback: (rect) {
                  if (shinePos < 0) {
                    return const LinearGradient(
                      colors: [Colors.transparent, Colors.transparent],
                    ).createShader(rect);
                  }
                  return LinearGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.0),
                      Colors.white.withValues(alpha: 0.55),
                      Colors.white.withValues(alpha: 0.0),
                    ],
                    stops: [
                      (shinePos - 0.18).clamp(0.0, 1.0),
                      shinePos.clamp(0.0, 1.0),
                      (shinePos + 0.18).clamp(0.0, 1.0),
                    ],
                  ).createShader(rect);
                },
                blendMode: BlendMode.srcATop,
                child: ClipOval(
                  child: Image.asset(
                    'assets/images/logo/app_icon.png',
                    width: 132,
                    height: 132,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Titre lettre par lettre ─────────────────────────────────────

  Widget _buildTitle(double t) {
    const title = 'IQ CROWN';
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < title.length; i++)
          if (title[i] == ' ')
            const SizedBox(width: 16)
          else
            Builder(
              builder: (context) {
                final start = 0.40 + i * 0.030;
                final tt = _interval(t, start, start + 0.26, Curves.easeOutBack);
                return Opacity(
                  opacity: tt.clamp(0.0, 1.0),
                  child: Transform.translate(
                    offset: Offset(0, 28 * (1 - tt)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Text(
                        title[i],
                        style: const TextStyle(
                          fontSize: 44,
                          fontWeight: FontWeight.w800,
                          color: AppColors.gold,
                          shadows: [
                            Shadow(color: AppColors.gold, blurRadius: 24),
                            Shadow(color: Colors.black, blurRadius: 6, offset: Offset(0, 3)),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
      ],
    );
  }

  Widget _buildSubtitle(double t, AppLocalization loc) {
    final tt = _interval(t, 0.68, 0.90, Curves.easeOut);
    return Opacity(
      opacity: tt,
      child: Transform.translate(
        offset: Offset(0, 16 * (1 - tt)),
        child: Text(
          loc.translate('test_intelligence'),
          style: TextStyle(
            fontSize: AppSizes.fontLg,
            color: AppColors.white.withValues(alpha: 0.75),
            letterSpacing: 3,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  // ── Loader : 3 points dorés rebondissants ───────────────────────

  Widget _buildLoader(double amb) {
    final sec = amb * 10; // secondes écoulées (cycle ambiant = 10s)
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (i) {
        final phase = sec * 2.2 - i * 0.55;
        final bounce = math.max(0.0, math.sin(phase));
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5),
          child: Transform.translate(
            offset: Offset(0, -7 * bounce),
            child: Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.gold.withValues(alpha: 0.55 + 0.45 * bounce),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.gold.withValues(alpha: 0.5 * bounce),
                    blurRadius: 8,
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }

  // ── Helpers ─────────────────────────────────────────────────────

  double _interval(double t, double start, double end, Curve curve) {
    if (t <= start) return 0;
    if (t >= end) return curve.transform(1);
    return curve.transform((t - start) / (end - start));
  }
}

// ══════════════════════════════════════════════════════════════════
// PEINTRES SUR MESURE
// ══════════════════════════════════════════════════════════════════

/// Fond : dégradé profond + deux nébuleuses orbitales + starfield.
class _SplashBackgroundPainter extends CustomPainter {
  final double t;
  late final List<_Star> _stars;

  _SplashBackgroundPainter(this.t) {
    final rng = math.Random(42);
    _stars = List.generate(70, (_) {
      return _Star(
        x: rng.nextDouble(),
        y: rng.nextDouble(),
        size: 0.6 + rng.nextDouble() * 1.6,
        phase: rng.nextDouble() * math.pi * 2,
        speed: 0.5 + rng.nextDouble() * 1.5,
        gold: rng.nextDouble() < 0.3,
      );
    });
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Dégradé de base.
    final base = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF05060F), Color(0xFF0D1226), Color(0xFF05060F)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, base);

    // Nébuleuse dorée (orbite lente).
    final n1 = Offset(
      w * (0.5 + 0.10 * math.sin(t * math.pi * 2)),
      h * (0.30 + 0.05 * math.cos(t * math.pi * 2)),
    );
    canvas.drawCircle(
      n1,
      w * 0.45,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.gold.withValues(alpha: 0.10),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: n1, radius: w * 0.45)),
    );

    // Nébuleuse violette (orbite opposée).
    final n2 = Offset(
      w * (0.55 + 0.12 * math.cos(t * math.pi * 2 + 1.7)),
      h * (0.78 + 0.06 * math.sin(t * math.pi * 2 + 1.7)),
    );
    canvas.drawCircle(
      n2,
      w * 0.5,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF4169E1).withValues(alpha: 0.12),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: n2, radius: w * 0.5)),
    );

    // Étoiles : scintillement + dérive lente vers le haut.
    for (final s in _stars) {
      final twinkle =
          0.25 + 0.55 * (0.5 + 0.5 * math.sin(t * math.pi * 2 * s.speed + s.phase));
      final y = ((s.y - t * 0.04 * s.speed) % 1.0 + 1.0) % 1.0;
      canvas.drawCircle(
        Offset(s.x * w, y * h),
        s.size,
        Paint()
          ..color = (s.gold ? AppColors.gold : Colors.white)
              .withValues(alpha: twinkle),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SplashBackgroundPainter old) => old.t != t;
}

class _Star {
  final double x, y, size, phase, speed;
  final bool gold;
  const _Star({
    required this.x,
    required this.y,
    required this.size,
    required this.phase,
    required this.speed,
    required this.gold,
  });
}

/// Anneau d'énergie : piste + deux arcs contrarotatifs qui se dessinent.
class _EnergyRingPainter extends CustomPainter {
  final double rotation;
  final double drawT;

  _EnergyRingPainter({required this.rotation, required this.drawT});

  @override
  void paint(Canvas canvas, Size size) {
    if (drawT <= 0) return;
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 6;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Piste.
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.white.withValues(alpha: 0.07),
    );

    void arc(double start, double sweep, Color color) {
      // Halo.
      canvas.drawArc(
        rect,
        start,
        sweep * drawT,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..strokeCap = StrokeCap.round
          ..color = color.withValues(alpha: 0.15),
      );
      // Trait.
      canvas.drawArc(
        rect,
        start,
        sweep * drawT,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round
          ..color = color,
      );
    }

    arc(rotation, 1.5, AppColors.gold);
    arc(rotation + math.pi, 1.0, const Color(0xFF6C8FFF));
    arc(rotation + math.pi * 1.5, 0.5, AppColors.gold);
  }

  @override
  bool shouldRepaint(covariant _EnergyRingPainter old) =>
      old.rotation != rotation || old.drawT != drawT;
}

/// Éclat de particules radial à l'atterrissage du logo (t: 0→1).
class _LogoBurstPainter extends CustomPainter {
  final double t;
  _LogoBurstPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final center = size.center(Offset.zero);
    final maxR = size.shortestSide / 2 + 14;
    final eased = Curves.easeOut.transform(t);
    const n = 26;
    for (var i = 0; i < n; i++) {
      final angle = i / n * math.pi * 2 + i * 0.35;
      final dist = eased * maxR * (0.7 + 0.3 * ((i * 7) % 5) / 5);
      final pos = center +
          Offset(math.cos(angle) * dist, math.sin(angle) * dist);
      final alpha = (1 - t) * (1 - t);
      final color = i.isEven ? AppColors.gold : const Color(0xFF6C8FFF);
      canvas.drawCircle(
        pos,
        2.6 * (1 - t) + 0.6,
        Paint()..color = color.withValues(alpha: alpha * 0.9),
      );
      // Traînée.
      canvas.drawCircle(
        center + Offset(math.cos(angle) * dist * 0.82, math.sin(angle) * dist * 0.82),
        1.4 * (1 - t) + 0.4,
        Paint()..color = color.withValues(alpha: alpha * 0.35),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LogoBurstPainter old) => old.t != t;
}
