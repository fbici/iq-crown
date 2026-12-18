import 'package:flutter/material.dart';

/// Provider du profil utilisateur.
/// Charge et gère les données du profil.
///
/// TODO: Charger le profil Firestore, gérer l'upload d'avatar.
class ProfileProvider extends ChangeNotifier {
  bool _isLoading = false;
  Map<String, dynamic>? _userData;

  bool get isLoading => _isLoading;
  Map<String, dynamic>? get userData => _userData;

  /// Charge le profil de l'utilisateur.
  Future<void> loadProfile(String userId) async {
    _isLoading = true;
    notifyListeners();

    try {
      // TODO: Charger depuis Firestore
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Met à jour le nom d'utilisateur.
  Future<void> updateUsername(String newUsername) async {
    // TODO: Mise à jour Firestore
    notifyListeners();
  }

  /// Met à jour l'avatar.
  Future<void> updateAvatar(String imagePath) async {
    // TODO: Upload vers Firebase Storage + mise à jour Firestore
    notifyListeners();
  }
}
