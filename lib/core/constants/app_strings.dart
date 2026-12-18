/// Chaînes de caractères statiques de l'application.
/// Les textes traduisibles seront gérés via le système de localisation.
class AppStrings {
  AppStrings._();

  // ── Général ───────────────────────────────────────────────────────
  static const String appName = 'IQ Crown';
  static const String loading = 'Chargement...';
  static const String error = 'Une erreur est survenue';
  static const String retry = 'Réessayer';
  static const String cancel = 'Annuler';
  static const String confirm = 'Confirmer';
  static const String ok = 'OK';

  // ── Auth ──────────────────────────────────────────────────────────
  static const String login = 'Connexion';
  static const String register = 'Inscription';
  static const String logout = 'Déconnexion';
  static const String email = 'Email';
  static const String password = 'Mot de passe';
  static const String forgotPassword = 'Mot de passe oublié ?';

  // ── Quiz ──────────────────────────────────────────────────────────
  static const String startQuiz = 'Commencer le quiz';
  static const String nextQuestion = 'Question suivante';
  static const String score = 'Score';
  static const String timeRemaining = 'Temps restant';
  static const String correctAnswer = 'Bonne réponse !';
  static const String wrongAnswer = 'Mauvaise réponse';

  // ── Millionaire ───────────────────────────────────────────────────
  static const String millionaireMode = 'Mode Millionnaire';
  static const String lifeline = 'Joker';
  static const String fiftyFifty = '50/50';
  static const String phoneAFriend = 'Téléphone à un ami';
  static const String askTheAudience = 'Demande au public';

  // ── Navigation ────────────────────────────────────────────────────
  static const String home = 'Accueil';
  static const String leaderboard = 'Classement';
  static const String profile = 'Profil';
  static const String settings = 'Paramètres';
}
