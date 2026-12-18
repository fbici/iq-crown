import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../../models/version_model.dart';
import '../../../repositories/firebase/version_repository.dart';

enum VersionStatus { upToDate, updateAvailable, forceUpdate }

class VersionProvider extends ChangeNotifier {
  final VersionRepository _repository;

  VersionProvider({VersionRepository? repository})
      : _repository = repository ?? FirestoreVersionRepository();

  VersionModel? _versionInfo;
  VersionStatus _status = VersionStatus.upToDate;
  String _currentVersion = '';
  bool _isLoading = false;

  VersionModel? get versionInfo => _versionInfo;
  VersionStatus get status => _status;
  String get currentVersion => _currentVersion;
  bool get isLoading => _isLoading;
  bool get needsUpdate => _status == VersionStatus.updateAvailable;
  bool get mustUpdate => _status == VersionStatus.forceUpdate;

  Future<void> checkVersion() async {
    _isLoading = true;
    notifyListeners();

    try {
      final packageInfo = await PackageInfo.fromPlatform();
      _currentVersion = packageInfo.version;

      final platform = _getPlatform();
      _versionInfo = await _repository.getVersionInfo(platform);

      if (_versionInfo!.isUnsupported(_currentVersion)) {
        _status = VersionStatus.forceUpdate;
      } else if (_versionInfo!.needsUpdate(_currentVersion)) {
        _status = _versionInfo!.forceUpdate
            ? VersionStatus.forceUpdate
            : VersionStatus.updateAvailable;
      } else {
        _status = VersionStatus.upToDate;
      }
    } catch (e) {
      debugPrint('[VersionProvider] Erreur checkVersion: $e');
      _status = VersionStatus.upToDate;
    }

    _isLoading = false;
    notifyListeners();
  }

  String _getPlatform() {
    if (defaultTargetPlatform == TargetPlatform.android) return 'android';
    if (defaultTargetPlatform == TargetPlatform.iOS) return 'ios';
    if (defaultTargetPlatform == TargetPlatform.windows) return 'windows';
    if (defaultTargetPlatform == TargetPlatform.macOS) return 'macos';
    if (defaultTargetPlatform == TargetPlatform.linux) return 'linux';
    return 'web';
  }

  String? get storeUrl {
    if (_versionInfo == null) return null;
    if (defaultTargetPlatform == TargetPlatform.android) {
      return _versionInfo!.playStoreUrl;
    }
    return _versionInfo!.appStoreUrl;
  }
}
