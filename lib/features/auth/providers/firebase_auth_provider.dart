import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/config/backend_mode.dart';
import '../../../core/services/cloud_functions_service.dart';
import '../../../core/services/country_service.dart';
import '../../../repositories/firebase/auth_repository.dart';
import '../../../repositories/firebase/firestore_user_repository.dart';
import '../../../repositories/firebase/leaderboard_repository.dart';
import '../../../models/user_model.dart';
import '../../../repositories/user_repository.dart';

class FirebaseAuthProvider extends ChangeNotifier {
  final AuthRepository _authRepository;
  final FirestoreUserRepository _firestoreRepository;
  final UserRepository _userRepository;
  final LeaderboardRepository _leaderboardRepository;
  final CloudFunctionsService _cloudFunctions;

  FirebaseAuthProvider({
    AuthRepository? authRepository,
    FirestoreUserRepository? firestoreRepository,
    UserRepository? userRepository,
    LeaderboardRepository? leaderboardRepository,
    CloudFunctionsService? cloudFunctions,
  })  : _authRepository = authRepository ?? FirebaseAuthRepository(),
        _firestoreRepository = firestoreRepository ?? FirestoreUserRepositoryImpl(),
        _userRepository = userRepository ?? LocalUserRepository(),
        _leaderboardRepository = leaderboardRepository ?? FirestoreLeaderboardRepository(),
        _cloudFunctions = cloudFunctions ?? CloudFunctionsService();

  User? _firebaseUser;
  UserModel? _user;
  bool _isLoading = false;
  String? _error;
  bool _accountBlocked = false;

  User? get firebaseUser => _firebaseUser;
  UserModel? get user => _user;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _firebaseUser != null;
  String? get error => _error;

  /// Vrai si l'email du compte connecté est vérifié.
  /// Les comptes Google/invité sont considérés comme vérifiés.
  bool get isEmailVerified {
    final u = _firebaseUser;
    if (u == null) return true;
    if (u.providerData.any((p) => p.providerId == 'password')) {
      return u.emailVerified;
    }
    return true;
  }

  /// Email du compte (vide si anonyme).
  String get email => _firebaseUser?.email ?? '';

  /// Envoie un code de vérification à l'email de l'utilisateur.
  /// Retourne null en cas de succès, sinon le message d'erreur.
  Future<String?> sendVerificationCode() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await _cloudFunctions.sendVerificationEmail();
      _isLoading = false;
      notifyListeners();
      return null;
    } catch (e) {
      debugPrint('[FirebaseAuthProvider] sendVerificationCode: $e');
      _error = CloudFunctionsService.friendlyError(e);
      _isLoading = false;
      notifyListeners();
      return _error;
    }
  }

  /// Valide le code saisi. Retourne null en cas de succès.
  Future<String?> verifyEmailCode(String code) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await _cloudFunctions.verifyEmailCode(code);
      // Recharge l'utilisateur pour refléter emailVerified = true.
      await _firebaseUser?.reload();
      _firebaseUser = _authRepository.currentUser;
      _isLoading = false;
      notifyListeners();
      return null;
    } catch (e) {
      debugPrint('[FirebaseAuthProvider] verifyEmailCode: $e');
      _error = CloudFunctionsService.friendlyError(e);
      _isLoading = false;
      notifyListeners();
      return _error;
    }
  }

  /// Recharge l'état Firebase (après clic sur un lien de vérification).
  Future<bool> refreshEmailVerified() async {
    try {
      await _firebaseUser?.reload();
      _firebaseUser = _authRepository.currentUser;
      notifyListeners();
      return isEmailVerified;
    } catch (_) {
      return isEmailVerified;
    }
  }

  /// Vrai si le statut Firestore (suspended/banned) interdit le jeu.
  /// Contrôlé au lancement (splash) et après chaque connexion.
  bool get isAccountBlocked => _accountBlocked;

  Future<void> initialize() async {
    _firebaseUser = _authRepository.currentUser;
    if (_firebaseUser != null) {
      await _loadUserFromFirestore();
      // Backfill email (comptes liés avant cette fonctionnalité) + sync
      // pour que le back-office affiche l'email et le pays.
      if (await _backfillEmail()) {
        try {
          await _firestoreRepository.syncUserToFirestore(_user!);
        } catch (e) {
          debugPrint('[FirebaseAuthProvider] Erreur sync backfill: $e');
        }
      }
      // Pays via IP (aucune permission) — fire-and-forget, caché 30 j.
      CountryService.ensureCountry(uid: _firebaseUser!.uid);
    }
    notifyListeners();
  }

  /// Complète l'email local avec celui du compte Firebase Auth.
  /// Retourne vrai si une correction a été faite.
  Future<bool> _backfillEmail() async {
    final fbEmail = _firebaseUser?.email ?? '';
    if (fbEmail.isEmpty || _user == null || _user!.email == fbEmail) {
      return false;
    }
    _user = _user!.copyWith(email: fbEmail);
    await _userRepository.saveUser(_user!);
    return true;
  }

  Future<User?> signInAnonymously() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _firebaseUser = await _authRepository.signInAnonymously();
      if (_firebaseUser != null) {
        await _createUserIfNotExists();
        await _loadUserFromFirestore();
      }
      _isLoading = false;
      notifyListeners();
      return _firebaseUser;
    } catch (e) {
      debugPrint('[FirebaseAuthProvider] Erreur signInAnonymously: $e');
      _error = e is AuthException ? e.message : e.toString();
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  Future<User?> signInWithGoogle() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _firebaseUser = await _authRepository.signInWithGoogle();
      if (_firebaseUser != null) {
        await _createUserIfNotExists();
        await _loadUserFromFirestore();
      }
      _isLoading = false;
      notifyListeners();
      return _firebaseUser;
    } catch (e) {
      debugPrint('[FirebaseAuthProvider] Erreur signInWithGoogle: $e');
      _error = e is AuthException ? e.message : e.toString();
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  Future<void> signOut() async {
    _isLoading = true;
    notifyListeners();

    try {
      await _authRepository.signOut();
      _firebaseUser = null;
      _user = null;
      _accountBlocked = false;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      debugPrint('[FirebaseAuthProvider] Erreur signOut: $e');
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Supprime définitivement le compte connecté (données + Auth).
  /// Retourne null en cas de succès, sinon le message d'erreur.
  /// - Mode serveur : Cloud Function deleteAccount (toutes données).
  /// - MODE INTÉRIMAIRE (sans billing) : suppression client directe
  ///   (firestore.rules autorise owner delete) — exigence Play Store
  ///   « in-app deletion » maintenue sans fonction déployée.
  Future<String?> deleteAccount() async {
    if (_firebaseUser == null) return 'Aucun compte connecté.';
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      if (!kServerProgressEnabled) {
        final uid = _firebaseUser!.uid;
        await _firestoreRepository.deleteAccountData(uid);
        await _leaderboardRepository.deleteEntry(uid);
        // Le compte Auth lui-même : nécessite une connexion récente
        // (règle Firebase) — sinon message explicite à l'utilisateur.
        await _firebaseUser!.delete();
      } else {
        await _cloudFunctions.deleteAccount();
      }
      // Clear de la session locale.
      try {
        await _authRepository.signOut();
      } catch (_) {}
      _firebaseUser = null;
      _user = null;
      _accountBlocked = false;
      _isLoading = false;
      notifyListeners();
      return null;
    } catch (e) {
      debugPrint('[FirebaseAuthProvider] deleteAccount: $e');
      if (e is FirebaseAuthException && e.code == 'requires-recent-login') {
        _error =
            'Pour votre sécurité, reconnectez-vous puis réessayez la suppression.';
      } else {
        _error = CloudFunctionsService.friendlyError(e);
      }
      _isLoading = false;
      notifyListeners();
      return _error;
    }
  }

  Future<void> syncUserToFirestore() async {
    if (_firebaseUser == null || _user == null) return;
    try {
      await _firestoreRepository.syncUserToFirestore(_user!);
      await _leaderboardRepository.updateLeaderboardEntry(_user!);
    } catch (e) {
      debugPrint('[FirebaseAuthProvider] Erreur sync Firestore: $e');
    }
  }

  Future<User?> signInWithEmail(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _firebaseUser = await _authRepository.signInWithEmail(email, password);
      if (_firebaseUser != null) {
        await _createUserIfNotExists();
        await _loadUserFromFirestore();
      }
      _isLoading = false;
      notifyListeners();
      return _firebaseUser;
    } catch (e) {
      debugPrint('[FirebaseAuthProvider] Erreur signInWithEmail: $e');
      _error = e is AuthException ? e.message : e.toString();
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  Future<User?> registerWithEmail(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _firebaseUser = await _authRepository.registerWithEmail(email, password);
      if (_firebaseUser != null) {
        await _createUserIfNotExists();
        await _loadUserFromFirestore();
      }
      _isLoading = false;
      notifyListeners();
      return _firebaseUser;
    } catch (e) {
      debugPrint('[FirebaseAuthProvider] Erreur registerWithEmail: $e');
      _error = e is AuthException ? e.message : e.toString();
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  Future<void> _createUserIfNotExists() async {
    if (_firebaseUser == null) return;

    // Load from local first
    _user = await _userRepository.loadUser();

    if (_user == null) {
      // Create new user
      final now = DateTime.now();
      _user = UserModel(
        id: _firebaseUser!.uid,
        username: _firebaseUser!.displayName ?? 'Joueur',
        email: _firebaseUser!.email ?? '',
        createdAt: now,
        lastActiveAt: now,
      );
      await _userRepository.saveUser(_user!);
    } else {
      // Update ID to match Firebase UID
      if (_user!.id != _firebaseUser!.uid) {
        _user = _user!.copyWith(id: _firebaseUser!.uid);
        await _userRepository.saveUser(_user!);
      }
    }

    // Backfill email : un utilisateur local créé avant la connexion
    // (invité) n'a pas d'email — le compte Google/enregistré si, et le
    // back-office affiche ce champ.
    await _backfillEmail();

    // Créer le document Firestore d'abord (règle de create: stats à 0),
    // puis pousser la progression locale :
    // - MODE INTÉRIMAIRE (sans billing) : écriture directe client
    //   (firestore.rules relaxées avec bornes) ;
    // - mode serveur : via la Cloud Function migrateGuestProgress.
    await _firestoreRepository.createUserIfNotExists(_user!);
    if (_user!.totalXp > 0 || _user!.coins > 0 || _user!.gamesPlayed > 0) {
      if (!kServerProgressEnabled) {
        try {
          await _firestoreRepository.syncUserToFirestore(_user!);
          await _leaderboardRepository.updateLeaderboardEntry(_user!);
        } catch (e) {
          debugPrint('[FirebaseAuthProvider] Erreur migration locale: $e');
        }
      } else {
        try {
          final migrated = await _cloudFunctions.migrateGuestProgress(
            totalXp: _user!.totalXp,
            coins: _user!.coins,
            gamesPlayed: _user!.gamesPlayed,
            gamesWon: _user!.gamesWon,
            bestScore: _user!.bestScore,
            averageAccuracy: _user!.averageAccuracy,
            averageResponseTime: _user!.averageResponseTime,
          );
          _user = _user!.copyWith(
            totalXp: migrated.newTotalXp,
            coins: migrated.newCoins,
            gamesPlayed: migrated.gamesPlayed,
            gamesWon: migrated.gamesWon,
            bestScore: migrated.bestScore,
            averageAccuracy: migrated.averageAccuracy,
            averageResponseTime: migrated.averageResponseTime,
            lastActiveAt: DateTime.now(),
          );
          await _userRepository.saveUser(_user!);
        } catch (e) {
          debugPrint('[FirebaseAuthProvider] Erreur migration progression: $e');
        }
      }
    }
  }

  Future<void> _loadUserFromFirestore() async {
    if (_firebaseUser == null) {
      _accountBlocked = false;
      return;
    }

    // Try to load from Firestore
    final firestoreUser = await _firestoreRepository.loadUser(_firebaseUser!.uid);

    if (firestoreUser != null) {
      // Compare with local user
      _user = await _userRepository.loadUser();

      if (_user == null) {
        // No local user, use Firestore data
        _user = firestoreUser;
        await _userRepository.saveUser(_user!);
      } else {
        // Les deux existent : merge guidé par le marqueur de dernière
        // écriture.
        //   - Côté Firestore, `updatedAt` change à chaque sync ET à
        //     chaque édition back-office (XP, coins, statut…) ;
        //   - Côté local, `lastActiveAt` est rafraîchi à chaque
        //     partie/action joueur (y compris hors-ligne).
        // Si Firestore est plus récent → la version serveur gagne (les
        // mods admin ne sont plus écrasés au lancement).
        // Sinon → la progression locale gagne et remonte vers Firestore.
        final localMarker = _user!.lastActiveAt;
        DateTime firestoreMarker = firestoreUser.lastActiveAt;
        if (firestoreUser.updatedAt != null &&
            firestoreUser.updatedAt!.isAfter(firestoreMarker)) {
          firestoreMarker = firestoreUser.updatedAt!;
        }
        final firestoreIsNewer = firestoreMarker.isAfter(localMarker);

        if (firestoreIsNewer) {
          // Version serveur adoptée localement — sans réécriture vers
          // Firestore (sinon on ré-écrirait les données admin).
          _user = firestoreUser.copyWith(
            achievements: _user!.achievements,
          );
          await _userRepository.saveUser(_user!);
        } else {
          _user = _user!.copyWith(
            email: firestoreUser.email.isNotEmpty
                ? firestoreUser.email
                : _user!.email,
            username: firestoreUser.username.isNotEmpty
                ? firestoreUser.username
                : _user!.username,
            // Le statut appartient à l'admin: toujours adopter la valeur
            // serveur (protège bannissements/suspensions).
            status: firestoreUser.status,
          );
          await _userRepository.saveUser(_user!);
          // Sync local data (with progress) to Firestore
          try {
            await _firestoreRepository.syncUserToFirestore(_user!);
          } catch (e) {
            debugPrint('[FirebaseAuthProvider] Erreur sync local to Firestore: $e');
          }
        }
      }
    } else {
      // No Firestore user, load from local
      _user = await _userRepository.loadUser();
      if (_user != null) {
        // Sync local to Firestore
        await _firestoreRepository.createUserIfNotExists(_user!);
      }
    }

    // Statut admin (active/suspended/banned) → blocage au lancement.
    _accountBlocked = _user != null && _user!.status != 'active';
  }
}
