import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localization.dart';
import '../../../core/services/sound_service.dart';

/// Panneau « Continuer ? » après une mauvaise réponse — design premium.
///
/// Séquence automatique :
/// 1. [revealDelay] : le widget reste INVISIBLE — le joueur lit son
///    erreur (rouge), la bonne réponse (vert) et le feedback sans qu'aucun
///    voile ni compteur ne masque l'écran ;
/// 2. le panneau glisse depuis le bas (sans couvrir les réponses, qui
///    restent visibles) et le décompte de [seconds] démarre, rythmé par
///    un tic-tac ;
/// 3. « Regarder une pub » fige le compteur pendant la vidéo ; si la pub
///    échoue, le décompte redémarre au lieu de tuer la partie.
class RewardCountdownBar extends StatefulWidget {
  final Future<bool> Function() onWatch;
  final VoidCallback onQuit;
  final VoidCallback onTimeout;
  final int seconds;
  final String title;
  final String subtitle;
  final String watchLabel;
  final String quitLabel;
  final IconData? rewardIcon;
  final String? rewardText;

  /// Durée pendant laquelle le widget reste invisible pour laisser
  /// voir le déroulé de la réponse (rouge/vert + feedback).
  final Duration revealDelay;

  const RewardCountdownBar({
    super.key,
    required this.onWatch,
    required this.onQuit,
    required this.onTimeout,
    this.seconds = 10,
    this.title = 'CONTINUER ?',
    this.subtitle = 'La partie se termine dans',
    this.watchLabel = 'Regarder une pub',
    this.quitLabel = 'Abandonner',
    this.rewardIcon,
    this.rewardText,
    this.revealDelay = const Duration(milliseconds: 1800),
  });

  @override
  State<RewardCountdownBar> createState() => _RewardCountdownBarState();
}

class _RewardCountdownBarState extends State<RewardCountdownBar>
    with TickerProviderStateMixin {
  late int _remaining;
  Timer? _timer;
  Timer? _revealTimer;
  bool _revealed = false;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  late AnimationController _glowController;
  late Animation<double> _glowAnimation;
  late AnimationController _enterController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;
  late AnimationController _shimmerController;
  late Animation<double> _shimmerAnimation;

  @override
  void initState() {
    super.initState();
    _remaining = widget.seconds;

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _glowAnimation = Tween<double>(begin: 0.3, end: 0.8).animate(
      CurvedAnimation(parent: _glowController, curve: Curves.easeInOut),
    );

    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();
    _shimmerAnimation = Tween<double>(begin: -1.0, end: 2.0).animate(
      CurvedAnimation(parent: _shimmerController, curve: Curves.linear),
    );

    _enterController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.30),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _enterController, curve: Curves.easeOutCubic),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _enterController, curve: Curves.easeOut),
    );

    // Phase 1: invisible — laisser voir la réponse avant le panneau.
    if (widget.revealDelay <= Duration.zero) {
      _revealed = true;
      _enterController.forward();
      _pauseMusic();
      _startTimer();
    } else {
      _revealTimer = Timer(widget.revealDelay, () {
        if (!mounted) return;
        setState(() => _revealed = true);
        _enterController.forward();
        _pauseMusic();
        _startTimer();
        SoundService().playTick();
      });
    }
  }

  /// La musique de fond se tait pendant le décompte (tic-tac bien audible).
  void _pauseMusic() {
    SoundService().pauseBackgroundMusic();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _remaining--);
      if (_remaining <= 0) {
        timer.cancel();
        widget.onTimeout();
        return;
      }
      // Tic-tac alterné, rythme d'horloge.
      if (_remaining.isEven) {
        SoundService().playTick();
      } else {
        SoundService().playTock();
      }
    });
  }

  /// Appui sur « Regarder une pub » : le compteur se fige pendant la
  /// vidéo (pas de timeout en plein milieu d'une pub). Si la pub échoue,
  /// on redonne une chance complète plutôt que de quitter la partie.
  Future<void> _handleWatch() async {
    _timer?.cancel();
    final watched = await widget.onWatch();
    if (!mounted || watched) return;
    setState(() => _remaining = widget.seconds);
    _startTimer();
    SoundService().playTick();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _revealTimer?.cancel();
    _pulseController.dispose();
    _glowController.dispose();
    _enterController.dispose();
    _shimmerController.dispose();
    // Décompte terminé (succès, abandon ou timeout) : la musique reprend.
    SoundService().resumeBackgroundMusic();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Phase 1: on ne masque PAS l'écran — réponse rouge/vert visible.
    if (!_revealed) return const SizedBox.shrink();

    final loc = AppLocalization.of(context);
    final title = widget.title == 'CONTINUER ?' ? loc.translate('continue_question') : widget.title;
    final subtitle = widget.subtitle == 'La partie se termine dans' ? loc.translate('game_ends_in') : widget.subtitle;
    final watchLabel = widget.watchLabel == 'Regarder une pub' ? loc.translate('watch_ad') : widget.watchLabel;
    final quitLabel = widget.quitLabel == 'Abandonner' ? loc.translate('give_up') : widget.quitLabel;
    final progress = _remaining / widget.seconds;
    final isWarning = _remaining <= 3;
    final accentColor = isWarning ? const Color(0xFFFF3B5C) : AppColors.gold;

    return Material(
      color: Colors.transparent,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // ── Voile dégradé : transparent sur les réponses (haut),
          //    sombre derrière le panneau (bas) ──
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.30, 0.75, 1.0],
                  colors: [
                    Colors.black.withValues(alpha: 0.0),
                    Colors.black.withValues(alpha: 0.45),
                    Colors.black.withValues(alpha: 0.75),
                  ],
                ),
              ),
            ),
          ),
          // ── Panneau glissé par le bas (les réponses restent lisibles) ──
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                  child: _buildCard(accentColor, progress, isWarning, title, subtitle, watchLabel, quitLabel),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(Color accentColor, double progress, bool isWarning, String title, String subtitle, String watchLabel, String quitLabel) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 40, sigmaY: 40),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 22),
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                const Color(0xFF1A1E31).withValues(alpha: 0.97),
                const Color(0xFF0B0E1A).withValues(alpha: 0.99),
              ],
            ),
            border: Border(
              top: BorderSide(color: accentColor.withValues(alpha: 0.35), width: 1.5),
            ),
            boxShadow: [
              BoxShadow(
                color: accentColor.withValues(alpha: 0.12),
                blurRadius: 40,
                spreadRadius: 4,
              ),
              const BoxShadow(
                color: Color(0x80000000),
                blurRadius: 30,
                offset: Offset(0, -8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Poignée ──
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),

              // ── En-tête : infos à gauche, anneau de décompte à droite ──
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (widget.rewardIcon != null) ...[
                    AnimatedBuilder(
                      animation: _glowController,
                      builder: (context, _) {
                        return Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                accentColor.withValues(alpha: _glowAnimation.value * 0.30),
                                accentColor.withValues(alpha: _glowAnimation.value * 0.06),
                                Colors.transparent,
                              ],
                            ),
                          ),
                          child: Icon(widget.rewardIcon, color: accentColor, size: 26),
                        );
                      },
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── Titre avec shimmer ──
                        AnimatedBuilder(
                          animation: _shimmerController,
                          builder: (context, child) {
                            return ShaderMask(
                              shaderCallback: (bounds) {
                                return LinearGradient(
                                  colors: [accentColor, Colors.white, accentColor],
                                  stops: [
                                    (_shimmerAnimation.value - 0.3).clamp(0.0, 1.0),
                                    _shimmerAnimation.value.clamp(0.0, 1.0),
                                    (_shimmerAnimation.value + 0.3).clamp(0.0, 1.0),
                                  ],
                                ).createShader(bounds);
                              },
                              child: child,
                            );
                          },
                          child: Text(
                            title,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: 1.4,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.white.withValues(alpha: 0.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),

                  // ── Anneau de décompte ──
                  ScaleTransition(
                    scale: _pulseAnimation,
                    child: SizedBox(
                      width: 74,
                      height: 74,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          // Halo
                          Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: accentColor.withValues(alpha: isWarning ? 0.4 : 0.15),
                                  blurRadius: isWarning ? 28 : 16,
                                  spreadRadius: isWarning ? 5 : 1,
                                ),
                              ],
                            ),
                          ),
                          // Piste
                          CircularProgressIndicator(
                            value: 1.0,
                            strokeWidth: 4,
                            backgroundColor: Colors.white.withValues(alpha: 0.06),
                            strokeCap: StrokeCap.round,
                          ),
                          // Progression
                          CircularProgressIndicator(
                            value: progress,
                            strokeWidth: 4,
                            valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                            strokeCap: StrokeCap.round,
                          ),
                          // Nombre
                          Center(
                            child: Text(
                              '$_remaining',
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w900,
                                color: accentColor,
                                height: 1,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // ── Bouton principal : regarder la pub ──
              GestureDetector(
                onTap: _handleWatch,
                child: AnimatedBuilder(
                  animation: _shimmerController,
                  builder: (context, child) {
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [accentColor, accentColor.withValues(alpha: 0.85), accentColor],
                          stops: [
                            (_shimmerAnimation.value - 0.3).clamp(0.0, 1.0),
                            _shimmerAnimation.value.clamp(0.0, 1.0),
                            (_shimmerAnimation.value + 0.3).clamp(0.0, 1.0),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: accentColor.withValues(alpha: 0.30),
                            blurRadius: 18,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 21),
                          const SizedBox(width: 10),
                          Text(
                            watchLabel,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),

              // ── Bouton fantôme : abandonner ──
              GestureDetector(
                onTap: widget.onQuit,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                  ),
                  child: Center(
                    child: Text(
                      quitLabel,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.45),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
