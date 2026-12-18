import 'package:flutter/material.dart';

/// Provider de gestion de l'authentification.
/// Gère l'état de connexion de l'utilisateur.
///
/// TODO: Intégrer Firebase Auth + états (loading, authenticated, error).
class AuthProvider extends ChangeNotifier {
  bool _isLoading = false;
  bool _isAuthenticated = false;
  String? _errorMessage;
  String? _userId;

  bool get isLoading => _isLoading;
  bool get isAuthenticated => _isAuthenticated;
  String? get errorMessage => _errorMessage;
  String? get userId => _userId;

  /// Connecte un utilisateur avec email et mot de passe.
  Future<void> signIn({required String email, required String password}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // TODO: await FirebaseAuth.instance.signInWithEmailAndPassword(...)
      _isAuthenticated = true;
      _userId = 'temp_user_id';
    } catch (e) {
      debugPrint('[AuthProvider] Erreur signIn: $e');
      _errorMessage = 'Erreur de connexion';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Inscrit un nouvel utilisateur.
  Future<void> signUp({
    required String username,
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // TODO: Créer le compte Firebase Auth + document Firestore
      _isAuthenticated = true;
      _userId = 'temp_user_id';
    } catch (e) {
      debugPrint('[AuthProvider] Erreur signUp: $e');
      _errorMessage = 'Erreur d\'inscription';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Déconnecte l'utilisateur actuel.
  Future<void> signOut() async {
    // TODO: await FirebaseAuth.instance.signOut()
    _isAuthenticated = false;
    _userId = null;
    notifyListeners();
  }
}
