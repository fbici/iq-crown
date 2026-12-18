import 'package:flutter/material.dart';

/// Écran d'inscription.
/// Permet à un nouvel utilisateur de créer un compte.
///
/// TODO: Formulaire avec pseudo, email, mot de passe + validation.
class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Inscription')),
      body: const Center(
        child: Text('Écran d\'inscription — à implémenter'),
      ),
    );
  }
}
