import 'package:flutter/material.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/services/sound_service.dart';
import '../../../core/localization/app_localization.dart';

class SettingsProvider extends ChangeNotifier {
  final StorageService _storage = StorageService();
  final SoundService _soundService = SoundService();

  bool _soundEnabled = true;
  bool _musicEnabled = true;
  bool _notificationsEnabled = true;
  String _language = 'fr';
  bool _initialized = false;

  bool get soundEnabled => _soundEnabled;
  bool get musicEnabled => _musicEnabled;
  bool get notificationsEnabled => _notificationsEnabled;
  String get language => _language;
  bool get initialized => _initialized;

  Locale get locale {
    switch (_language) {
      case 'en':
        return AppLocalization.enLocale;
      case 'es':
        return AppLocalization.esLocale;
      case 'pt':
        return AppLocalization.ptLocale;
      case 'zh':
        return AppLocalization.zhLocale;
      case 'ar':
        return AppLocalization.arLocale;
      case 'ja':
        return AppLocalization.jaLocale;
      case 'ko':
        return AppLocalization.koLocale;
      case 'de':
        return AppLocalization.deLocale;
      case 'hi':
        return AppLocalization.hiLocale;
      case 'ru':
        return AppLocalization.ruLocale;
      case 'sw':
        return AppLocalization.swLocale;
      default:
        return AppLocalization.frLocale;
    }
  }

  Future<void> initialize() async {
    if (_initialized) return;
    _soundEnabled = await _storage.getBool('settings_sound', defaultValue: true);
    _musicEnabled = await _storage.getBool('settings_music', defaultValue: true);
    _notificationsEnabled = await _storage.getBool('settings_notifications', defaultValue: true);
    _language = await _storage.getString('settings_language') ?? 'fr';
    _initialized = true;

    _soundService.toggleSound(_soundEnabled);
    _soundService.toggleMusic(_musicEnabled);

    // Démarrer la musique de fond si activée
    if (_musicEnabled) {
      _soundService.startBackgroundMusic();
    }

    notifyListeners();
  }

  Future<void> toggleSound(bool value) async {
    _soundEnabled = value;
    await _storage.saveBool('settings_sound', value);
    _soundService.toggleSound(value);
    notifyListeners();
  }

  Future<void> toggleMusic(bool value) async {
    _musicEnabled = value;
    await _storage.saveBool('settings_music', value);
    _soundService.toggleMusic(value);
    if (value) {
      _soundService.startBackgroundMusic();
    } else {
      _soundService.stopBackgroundMusic();
    }
    notifyListeners();
  }

  Future<void> toggleNotifications(bool value) async {
    _notificationsEnabled = value;
    await _storage.saveBool('settings_notifications', value);
    notifyListeners();
  }

  Future<void> setLanguage(String lang) async {
    _language = lang;
    await _storage.saveString('settings_language', lang);
    notifyListeners();
  }
}
