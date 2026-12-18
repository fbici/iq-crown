import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Erreur d'authentification avec message utilisateur en français.
class AuthException implements Exception {
  final String message;
  final String? code;
  AuthException(this.message, {this.code});
  @override
  String toString() => message;
}

String _frMessage(Object e) {
  if (e is FirebaseAuthException) {
    switch (e.code) {
      case 'invalid-email':
        return 'Adresse email invalide.';
      case 'user-disabled':
        return 'Ce compte a été désactivé.';
      case 'user-not-found':
        return 'Aucun compte trouvé avec cet email.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Mot de passe incorrect.';
      case 'email-already-in-use':
        return 'Un compte existe déjà avec cet email.';
      case 'weak-password':
        return 'Mot de passe trop faible (6 caractères min.).';
      case 'network-request-failed':
        return 'Pas de connexion internet.';
      case 'too-many-requests':
        return 'Trop de tentatives. Réessayez plus tard.';
      case 'operation-not-allowed':
        return 'Méthode de connexion désactivée dans Firebase Console.';
      case 'requires-recent-login':
        return 'Reconnectez-vous pour effectuer cette action.';
      case 'account-exists-with-different-credential':
        return 'Un compte existe déjà avec cet email mais une autre méthode.';
      case 'invalid-api-key':
        return 'Configuration Firebase invalide (API key).';
      case 'app-not-authorized':
        return 'Application non autorisée (vérifier SHA-1 Firebase).';
      case 'unauthorized-domain':
        return 'Domaine non autorisé.';
      case 'operation-not-supported-in-this-environment':
        return 'Opération non supportée sur cet appareil.';
      default:
        return e.message ?? 'Erreur de connexion (${e.code}).';
    }
  }
  if (e is AuthException) return e.message;
  final s = e.toString();
  // Erreurs Google Sign-In / réseau fréquentes
  if (s.contains('PWNED_PASSWORD') || s.contains('10:')) {
    return 'Configuration Google Sign-In incorrecte (SHA-1 manquant ?).';
  }
  if (s.contains('NetworkException') || s.contains('SocketException')) {
    return 'Pas de connexion internet.';
  }
  if (s.contains('sign_in_canceled') || s.contains('SIG_IN_CANCELLED')) {
    return 'Connexion Google annulée.';
  }
  return 'Erreur de connexion. Réessayez.';
}

abstract class AuthRepository {
  Future<User?> signInAnonymously();
  Future<User?> signInWithGoogle();
  Future<User?> signInWithEmail(String email, String password);
  Future<User?> registerWithEmail(String email, String password);
  Future<void> signOut();
  User? get currentUser;
  Stream<User?> get authStateChanges;
}

class FirebaseAuthRepository implements AuthRepository {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  @override
  User? get currentUser => _auth.currentUser;

  @override
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  @override
  Future<User?> signInAnonymously() async {
    try {
      final result = await _auth.signInAnonymously();
      return result.user;
    } catch (e) {
      debugPrint('[AuthRepository] Erreur signInAnonymously: $e');
      throw AuthException(_frMessage(e));
    }
  }

  @override
  Future<User?> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        // L'utilisateur a annulé la boîte de dialogue Google.
        throw AuthException('Connexion Google annulée.');
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final result = await _auth.signInWithCredential(credential);
      return result.user;
    } catch (e) {
      debugPrint('[AuthRepository] Erreur signInWithGoogle: $e');
      throw AuthException(_frMessage(e));
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
    await _auth.signOut();
  }

  @override
  Future<User?> signInWithEmail(String email, String password) async {
    try {
      final result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return result.user;
    } catch (e) {
      debugPrint('[AuthRepository] Erreur signInWithEmail: $e');
      throw AuthException(_frMessage(e));
    }
  }

  @override
  Future<User?> registerWithEmail(String email, String password) async {
    try {
      final result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      return result.user;
    } catch (e) {
      debugPrint('[AuthRepository] Erreur registerWithEmail: $e');
      throw AuthException(_frMessage(e));
    }
  }
}
