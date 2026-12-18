/// Extensions Dart réutilisables sur les types courants.
extension StringExtensions on String {
  /// Capitalise la première lettre.
  String get capitalize {
    if (isEmpty) return this;
    return '${this[0].toUpperCase()}${substring(1)}';
  }

  /// Vérifie si la chaîne est un email valide.
  bool get isValidEmail {
    return RegExp(r'^[\w-.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(this);
  }

  /// Tronque la chaîne à la longueur donnée.
  String truncate(int maxLength, {String suffix = '...'}) {
    if (length <= maxLength) return this;
    return '${substring(0, maxLength)}$suffix';
  }
}

extension IntExtensions on int {
  /// Formate un entier en durée (ex: 90 → "01:30").
  String get asDuration {
    final minutes = this ~/ 60;
    final secs = this % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }
}
