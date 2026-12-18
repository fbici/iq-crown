/// Chemins vers les assets de l'application (images, animations, sons).
class AppAssets {
  AppAssets._();

  // ── Images ────────────────────────────────────────────────────────
  static const String _images = 'assets/images';
  static const String logo = '$_images/logo.png';
  static const String logoGold = '$_images/logo_gold.png';
  static const String avatarDefault = '$_images/avatar_default.png';
  static const String backgroundPattern = '$_images/bg_pattern.png';

  // ── Animations (Lottie) ───────────────────────────────────────────
  static const String _animations = 'assets/animations';
  static const String trophy = '$_animations/trophy.json';
  static const String confetti = '$_animations/confetti.json';
  static const String loading = '$_animations/loading.json';
  static const String correctAnswer = '$_animations/correct.json';
  static const String wrongAnswer = '$_animations/wrong.json';

  // ── Sons ──────────────────────────────────────────────────────────
  // AssetSource utilise le relatif depuis assets/ (défini dans pubspec.yaml)
  static const String _sounds = 'sounds';
  static const String clickSound = '$_sounds/click.wav';
  static const String correctSound = '$_sounds/correct.wav';
  static const String wrongSound = '$_sounds/wrong.wav';
  static const String victorySound = '$_sounds/victory.wav';
  static const String defeatSound = '$_sounds/defeat.wav';
  static const String timerWarningSound = '$_sounds/timer_warning.wav';
  static const String countdownSound = '$_sounds/countdown.wav';
  static const String bgMusic = '$_sounds/background_music.wav';
}
