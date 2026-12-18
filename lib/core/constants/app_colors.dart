import 'package:flutter/material.dart';

/// Palette de couleurs principale d'IQ Crown.
/// Identité : bleu nuit, bleu royal, or et blanc.
/// Centralise toutes les couleurs utilisées dans l'application.
class AppColors {
  AppColors._();

  // ── Couleurs principales ──────────────────────────────────────────
  static const Color background = Color(0xFF0A0E21); // bleu nuit
  static const Color gold = Color(0xFFFFD700); // or
  static const Color white = Color(0xFFFFFFFF); // blanc
  static const Color accentBlue = Color(0xFF4169E1); // bleu royal

  // ── Variantes ─────────────────────────────────────────────────────
  static const Color backgroundLight = Color(0xFF1A1E31);
  static const Color backgroundCard = Color(0xFF141829);
  static const Color goldDark = Color(0xFFB8960A);
  static const Color goldLight = Color(0xFFFFE44D);

  // ── Texte ─────────────────────────────────────────────────────────
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFB0B3C5);
  static const Color textMuted = Color(0xFF6B6E80);

  // ── Sémantiques ───────────────────────────────────────────────────
  static const Color success = Color(0xFF4CAF50);
  static const Color error = Color(0xFFE53935);
  static const Color warning = Color(0xFFFFA726);
  static const Color info = Color(0xFF4169E1);
}
