import 'package:flutter/material.dart';

/// Écran de connexion.
/// Permet à l'utilisateur de se connecter par email/mot de passe.
///
/// TODO: Implémenter les champs de saisie, validation et appel Firebase Auth.
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Connexion')),
      body: const Center(
        child: Text('Écran de connexion — à implémenter'),
      ),
    );
  }
}
