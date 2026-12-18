import 'package:flutter/material.dart';

/// Système de responsive pour IQ Crown.
/// Adapte les tailles et espacements selon la taille de l'écran.
class AppResponsive {
  AppResponsive._();

  static const double _smallPhone = 360;
  static const double _tablet = 600;

  /// Retourne le type d'appareil
  static DeviceType getDeviceType(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < _smallPhone) return DeviceType.smallPhone;
    if (width < _tablet) return DeviceType.normalPhone;
    return DeviceType.tablet;
  }

  /// Scale factor pour les textes (1.0 = normal, 0.9 = petit, 1.1 = tablette)
  static double getTextScale(BuildContext context) {
    final type = getDeviceType(context);
    switch (type) {
      case DeviceType.smallPhone:
        return 0.9;
      case DeviceType.normalPhone:
        return 1.0;
      case DeviceType.tablet:
        return 1.1;
    }
  }

  /// Padding horizontal adapté à l'écran
  static double getHorizontalPadding(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < _smallPhone) return 12;
    if (width < _tablet) return 16;
    return 32;
  }

  /// Nombre de colonnes pour une grille
  static int getGridColumns(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < _smallPhone) return 1;
    if (width < _tablet) return 2;
    return 3;
  }

  /// Taille maximale du contenu
  static double getMaxContentWidth(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width > 600) return 600;
    return width;
  }
}

enum DeviceType { smallPhone, normalPhone, tablet }
