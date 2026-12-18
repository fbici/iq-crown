import 'dart:io';
import 'package:flutter/material.dart';

/// Script pour générer des placeholders de logo IQ Crown.
class LogoPlaceholderGenerator {
  Future<void> generateAll() async {
    await _createDirectories();
  }

  Future<void> _createDirectories() async {
    final logoDir = Directory('assets/images/logo');
    final brandingDir = Directory('assets/images/branding');

    if (!await logoDir.exists()) {
      await logoDir.create(recursive: true);
    }

    if (!await brandingDir.exists()) {
      await brandingDir.create(recursive: true);
    }
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final generator = LogoPlaceholderGenerator();
  await generator.generateAll();
}
