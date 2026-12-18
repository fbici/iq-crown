import 'dart:async';
import 'package:flutter/material.dart';
import '../../../models/app_notification.dart';
import '../../../repositories/firebase/notification_repository.dart';

class NotificationProvider extends ChangeNotifier {
  final NotificationRepository _repository;
  StreamSubscription<List<AppNotification>>? _subscription;
  Timer? _timeout;

  NotificationProvider({NotificationRepository? repository})
      : _repository = repository ?? FirestoreNotificationRepository();

  List<AppNotification> _notifications = [];
  bool _isLoading = false;
  String? _userId;

  List<AppNotification> get notifications => _notifications;
  bool get isLoading => _isLoading;
  int get unreadCount => _notifications.where((n) => !n.read).length;
  bool get hasUnread => unreadCount > 0;

  void subscribe(String userId) {
    _userId = userId;
    _isLoading = true;
    notifyListeners();

    _subscription?.cancel();
    _timeout?.cancel();
    _timeout = Timer(const Duration(seconds: 5), () {
      if (_isLoading) {
        _isLoading = false;
        notifyListeners();
      }
    });
    _subscription = _repository.watchNotifications(userId).listen(
      (notifications) {
        _notifications = notifications;
        _isLoading = false;
        _timeout?.cancel();
        notifyListeners();
      },
      onError: (e) {
        debugPrint('[NotificationProvider] Stream error: $e');
        _isLoading = false;
        _timeout?.cancel();
        notifyListeners();
      },
    );
  }

  void unsubscribe() {
    _subscription?.cancel();
    _subscription = null;
    _userId = null;
    _notifications = [];
    notifyListeners();
  }

  Future<void> markAsRead(String notificationId) async {
    if (_userId == null) return;
    await _repository.markAsRead(_userId!, notificationId);
  }

  Future<void> markAllAsRead() async {
    if (_userId == null) return;
    await _repository.markAllAsRead(_userId!);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
