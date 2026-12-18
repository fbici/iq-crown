import 'package:flutter/material.dart';
import '../../../models/announcement_model.dart';
import '../../../repositories/firebase/announcement_repository.dart';

class AnnouncementProvider extends ChangeNotifier {
  final AnnouncementRepository _repository;

  AnnouncementProvider({AnnouncementRepository? repository})
      : _repository = repository ?? FirestoreAnnouncementRepository();

  List<AnnouncementModel> _activeAnnouncements = [];
  bool _isLoading = false;
  String? _error;
  bool _bannerDismissed = false;

  List<AnnouncementModel> get activeAnnouncements => _activeAnnouncements;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get hasActiveAnnouncement => _activeAnnouncements.isNotEmpty && !_bannerDismissed;
  AnnouncementModel? get topAnnouncement =>
      _activeAnnouncements.isNotEmpty ? _activeAnnouncements.first : null;

  Future<void> loadActiveAnnouncements() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _activeAnnouncements = await _repository.getActiveAnnouncements();
      _bannerDismissed = false;
    } catch (e) {
      debugPrint('[AnnouncementProvider] Erreur loadActiveAnnouncements: $e');
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  void dismissBanner() {
    _bannerDismissed = true;
    notifyListeners();
  }
}
