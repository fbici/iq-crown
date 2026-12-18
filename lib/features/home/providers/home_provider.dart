import 'package:flutter/material.dart';

/// Provider de l'écran d'accueil.
/// Charge les catégories et les données du tableau de bord.
///
/// TODO: Charger les catégories depuis Firestore, gérer le cache local.
class HomeProvider extends ChangeNotifier {
  bool _isLoading = false;
  List<dynamic> _categories = [];

  bool get isLoading => _isLoading;
  List<dynamic> get categories => _categories;

  /// Charge les catégories disponibles.
  Future<void> loadCategories() async {
    _isLoading = true;
    notifyListeners();

    try {
      // TODO: Charger depuis Firestore
      _categories = [];
    } catch (e) {
      debugPrint('HomeProvider: erreur chargement catégories');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
