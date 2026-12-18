import 'package:flutter/material.dart';

/// Fonctions utilitaires générales réutilisables.
class Helpers {
  Helpers._();

  /// Formate un score avec séparateurs de milliers.
  /// Ex: 12500 → "12 500"
  static String formatScore(int score) {
    return score.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]} ',
    );
  }

  /// Formate une durée en mm:ss.
  static String formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  /// Retourne l'icône correspondant à une catégorie.
  static IconData getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'science':
        return Icons.science;
      case 'histoire':
      case 'history':
        return Icons.history_edu;
      case 'sport':
        return Icons.sports_soccer;
      case 'musique':
      case 'music':
        return Icons.music_note;
      case 'cinéma':
      case 'cinema':
        return Icons.movie;
      case 'géographie':
      case 'geography':
        return Icons.public;
      default:
        return Icons.quiz;
    }
  }

  /// Affiche un SnackBar stylisé.
  static void showSnackBar(
    BuildContext context, {
    required String message,
    bool isError = false,
    Duration duration = const Duration(seconds: 3),
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
        duration: duration,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  /// Retourne le pourcentage sous forme de string.
  static String formatPercentage(int value, int total) {
    if (total == 0) return '0%';
    return '${((value / total) * 100).round()}%';
  }
}
