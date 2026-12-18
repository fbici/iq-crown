import 'package:cloud_firestore/cloud_firestore.dart';

class VersionModel {
  final String latestVersion;
  final String minimumVersion;
  final bool forceUpdate;
  final String? playStoreUrl;
  final String? appStoreUrl;
  final String? releaseNotes;
  final DateTime? updatedAt;

  const VersionModel({
    this.latestVersion = '1.0.0',
    this.minimumVersion = '1.0.0',
    this.forceUpdate = false,
    this.playStoreUrl,
    this.appStoreUrl,
    this.releaseNotes,
    this.updatedAt,
  });

  bool needsUpdate(String currentVersion) {
    return _compareVersions(currentVersion, latestVersion) < 0;
  }

  bool isUnsupported(String currentVersion) {
    return _compareVersions(currentVersion, minimumVersion) < 0;
  }

  static int _compareVersions(String v1, String v2) {
    final parts1 = v1.split('.').map(int.parse).toList();
    final parts2 = v2.split('.').map(int.parse).toList();

    for (var i = 0; i < max(parts1.length, parts2.length); i++) {
      final p1 = i < parts1.length ? parts1[i] : 0;
      final p2 = i < parts2.length ? parts2[i] : 0;
      if (p1 != p2) return p1.compareTo(p2);
    }
    return 0;
  }

  static int max(int a, int b) => a > b ? a : b;

  factory VersionModel.fromMap(Map<String, dynamic> map) {
    return VersionModel(
      latestVersion: map['latestVersion'] as String? ?? '1.0.0',
      minimumVersion: map['minimumVersion'] as String? ?? '1.0.0',
      forceUpdate: map['forceUpdate'] as bool? ?? false,
      playStoreUrl: map['playStoreUrl'] as String?,
      appStoreUrl: map['appStoreUrl'] as String?,
      releaseNotes: map['releaseNotes'] as String?,
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'latestVersion': latestVersion,
      'minimumVersion': minimumVersion,
      'forceUpdate': forceUpdate,
      'playStoreUrl': playStoreUrl,
      'appStoreUrl': appStoreUrl,
      'releaseNotes': releaseNotes,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
