/// Validateurs de formulaires réutilisables.
class Validators {
  Validators._();

  /// Valide un email.
  static String? validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'L\'email est requis';
    }
    final emailRegex = RegExp(r'^[\w-.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(value)) {
      return 'Email invalide';
    }
    return null;
  }

  /// Valide un mot de passe (min 6 caractères).
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Le mot de passe est requis';
    }
    if (value.length < 6) {
      return 'Minimum 6 caractères';
    }
    return null;
  }

  /// Valide la confirmation du mot de passe.
  static String? validateConfirmPassword(String? value, String password) {
    final error = validatePassword(value);
    if (error != null) return error;
    if (value != password) {
      return 'Les mots de passe ne correspondent pas';
    }
    return null;
  }

  /// Valide un nom d'utilisateur (3-20 caractères, alphanumérique).
  static String? validateUsername(String? value) {
    if (value == null || value.isEmpty) {
      return 'Le nom d\'utilisateur est requis';
    }
    if (value.length < 3) {
      return 'Minimum 3 caractères';
    }
    if (value.length > 20) {
      return 'Maximum 20 caractères';
    }
    final usernameRegex = RegExp(r'^[a-zA-Z0-9_]+$');
    if (!usernameRegex.hasMatch(value)) {
      return 'Caractères alphanumériques uniquement';
    }
    return null;
  }

  /// Valide qu'un champ n'est pas vide.
  static String? validateRequired(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName est requis';
    }
    return null;
  }
}
