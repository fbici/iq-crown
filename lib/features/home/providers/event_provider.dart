import 'package:flutter/material.dart';
import '../../../models/event_model.dart';
import '../../../repositories/firebase/event_repository.dart';

class EventProvider extends ChangeNotifier {
  final EventRepository _repository;

  EventProvider({EventRepository? repository})
      : _repository = repository ?? FirestoreEventRepository();

  List<EventModel> _activeEvents = [];
  List<EventModel> _allEvents = [];
  bool _isLoading = false;
  String? _error;

  List<EventModel> get activeEvents => _activeEvents;
  List<EventModel> get allEvents => _allEvents;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get hasActiveEvents => _activeEvents.isNotEmpty;

  EventModel? get currentEvent => _activeEvents.isNotEmpty ? _activeEvents.first : null;

  Future<void> loadActiveEvents() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _activeEvents = await _repository.getActiveEvents();
    } catch (e) {
      debugPrint('[EventProvider] Erreur loadActiveEvents: $e');
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> loadAllEvents() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _allEvents = await _repository.getAllEvents();
    } catch (e) {
      debugPrint('[EventProvider] Erreur loadAllEvents: $e');
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }
}
