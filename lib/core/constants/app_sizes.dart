/// Dimensions et espacements standardisés de l'application.
class AppSizes {
  AppSizes._();

  // ── Espacement (système 4px) ─────────────────────────────────────
  static const double space4 = 4.0;
  static const double space8 = 8.0;
  static const double space12 = 12.0;
  static const double space16 = 16.0;
  static const double space24 = 24.0;
  static const double space32 = 32.0;

  // ── Alias pour compatibilité ──────────────────────────────────────
  static const double xs = space4;
  static const double sm = space8;
  static const double md = space16;
  static const double lg = space24;
  static const double xl = space32;
  static const double xxl = 48.0;

  // ── Rayons de bordure ─────────────────────────────────────────────
  static const double radiusSm = 8.0;
  static const double radiusMd = 12.0;
  static const double radiusLg = 16.0;
  static const double radiusXl = 24.0;
  static const double radiusCircular = 100.0;

  // ── Tailles de boutons ────────────────────────────────────────────
  static const double buttonHeight = 52.0;
  static const double buttonHeightSm = 40.0;
  static const double iconSize = 24.0;
  static const double iconSizeLg = 32.0;

  // ── Typographie ───────────────────────────────────────────────────
  static const double fontXs = 10.0;
  static const double fontSm = 12.0;
  static const double fontMd = 14.0;
  static const double fontLg = 18.0;
  static const double fontXl = 24.0;
  static const double fontXxl = 32.0;
  static const double fontDisplay = 48.0;

  // ── Animations ────────────────────────────────────────────────────
  static const Duration animationDuration = Duration(milliseconds: 250);

  static double? get xxs => null;
}
