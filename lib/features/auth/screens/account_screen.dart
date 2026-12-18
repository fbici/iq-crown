import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../providers/firebase_auth_provider.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Background gradient
          Container(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -0.3),
                radius: 1.2,
                colors: [
                  AppColors.gold.withValues(alpha: 0.12),
                  const Color(0xFF4169E1).withValues(alpha: 0.05),
                  Colors.black,
                ],
              ),
            ),
          ),
          SafeArea(
            child: Consumer<FirebaseAuthProvider>(
              builder: (context, provider, _) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const SizedBox(height: 20),
                      _buildAvatar(provider),
                      const SizedBox(height: 16),
                      _buildStatusBadge(provider),
                      if (provider.isAuthenticated && !provider.isEmailVerified) ...[
                        const SizedBox(height: 16),
                        _buildVerifyEmailBanner(context),
                      ],
                      const SizedBox(height: 24),
                      if (!provider.isAuthenticated) _buildLoginSection(context, provider),
                      if (provider.isAuthenticated) ...[
                        _buildUserInfoCard(provider),
                        const SizedBox(height: 16),
                        _buildLogoutButton(context, provider),
                        const SizedBox(height: 20),
                        _buildDeleteAccountButton(context, provider),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar(FirebaseAuthProvider provider) {
    return Center(
      child: SizedBox(
        width: 100,
        height: 100,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Glow
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: (provider.isAuthenticated ? AppColors.gold : Colors.white24)
                        .withValues(alpha: 0.3),
                    blurRadius: 30,
                    spreadRadius: 5,
                  ),
                ],
              ),
            ),
            // Outer ring
            Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: provider.isAuthenticated
                      ? [AppColors.gold, const Color(0xFFFFA000)]
                      : [Colors.white24, Colors.white12],
                ),
                border: Border.all(
                  color: (provider.isAuthenticated ? AppColors.gold : Colors.white24).withValues(alpha: 0.3),
                  width: 2,
                ),
              ),
            ),
            // Inner circle
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    AppColors.backgroundCard,
                    AppColors.backgroundLight,
                  ],
                ),
              ),
              child: Icon(
                provider.isAuthenticated ? Icons.person : Icons.person_outline,
                color: provider.isAuthenticated ? AppColors.gold : Colors.white24,
                size: 40,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(FirebaseAuthProvider provider) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: provider.isAuthenticated
              ? const Color(0xFF00FF88).withValues(alpha: 0.1)
              : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: provider.isAuthenticated
                ? const Color(0xFF00FF88).withValues(alpha: 0.3)
                : Colors.white.withValues(alpha: 0.1),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: provider.isAuthenticated ? const Color(0xFF00FF88) : Colors.white24,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              provider.isAuthenticated ? 'Connecté' : 'Non connecté',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: provider.isAuthenticated ? const Color(0xFF00FF88) : Colors.white38,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVerifyEmailBanner(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF59E0B).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.4)),
      ),
      child: Column(
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.warning_amber_rounded, color: Color(0xFFF59E0B), size: 20),
              SizedBox(width: 8),
              Text(
                'Email non vérifié',
                style: TextStyle(
                  color: Color(0xFFF59E0B),
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Vérifiez votre adresse pour sécuriser votre compte.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 42,
            child: ElevatedButton(
              onPressed: () => context.push('/verify-email'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF59E0B),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'Vérifier maintenant',
                style: TextStyle(
                  color: Colors.black,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginSection(BuildContext context, FirebaseAuthProvider provider) {
    return Column(
      children: [
        // Glassmorphism card for login
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.03),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Column(
            children: [
              const Icon(Icons.lock_outline, color: AppColors.gold, size: 32),
              const SizedBox(height: 12),
              const Text(
                'Connectez-vous',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Sauvegardez vos progrès et\njouez aux tournois',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.white.withValues(alpha: 0.5),
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 20),
              // Google button
              _buildGoogleButton(context, provider),
              const SizedBox(height: 12),
              // Email button
              _buildEmailButton(context, provider),
              const SizedBox(height: 12),
              // Guest button
              _buildGuestButton(context, provider),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildGoogleButton(BuildContext context, FirebaseAuthProvider provider) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: provider.isLoading
            ? null
            : () async {
                await provider.signInWithGoogle();
                if (context.mounted && provider.error != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(provider.error!),
                      backgroundColor: Colors.redAccent,
                    ),
                  );
                }
              },
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black87,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 2,
        ),
        child: provider.isLoading
            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black54))
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: SvgPicture.asset('assets/images/google_logo.svg'),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Continuer avec Google',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black87),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildGuestButton(BuildContext context, FirebaseAuthProvider provider) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        onPressed: provider.isLoading ? null : () => provider.signInAnonymously(),
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          side: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.person_outline, size: 20),
            SizedBox(width: 12),
            Text(
              'Continuer en mode invité',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUserInfoCard(FirebaseAuthProvider provider) {
    final user = provider.user;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInfoRow('Nom', user?.username ?? 'Joueur'),
          _buildInfoRow('Niveau', '${user?.level ?? 1}'),
          _buildInfoRow('XP Total', '${user?.totalXp ?? 0}'),
          _buildInfoRow('Coins', '${user?.coins ?? 0}'),
          _buildInfoRow('Parties', '${user?.gamesPlayed ?? 0}'),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.5))),
          Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
        ],
      ),
    );
  }

  Widget _buildEmailButton(BuildContext context, FirebaseAuthProvider provider) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        onPressed: provider.isLoading ? null : () => _showEmailLoginDialog(context, provider),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.accentBlue,
          side: BorderSide(color: AppColors.accentBlue.withValues(alpha: 0.3)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.email_outlined, size: 20),
            SizedBox(width: 12),
            Text(
              'Email & Mot de passe',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  void _showEmailLoginDialog(BuildContext context, FirebaseAuthProvider provider) {
    final emailController = TextEditingController();
    final passwordController = TextEditingController();
    bool isLogin = true;
    String? dialogError;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.backgroundCard,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            isLogin ? 'Connexion' : 'Inscription',
            style: const TextStyle(color: Colors.white),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Email',
                  hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.3)),
                  filled: true,
                  fillColor: AppColors.background,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: passwordController,
                obscureText: true,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Mot de passe',
                  hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.3)),
                  filled: true,
                  fillColor: AppColors.background,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              if (dialogError != null) ...[
                const SizedBox(height: 10),
                Text(
                  dialogError!,
                  style: const TextStyle(color: Colors.redAccent, fontSize: 12),
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    final email = emailController.text.trim();
                    final password = passwordController.text.trim();
                    if (email.isEmpty || password.isEmpty) {
                      setDialogState(() => dialogError = 'Email et mot de passe requis.');
                      return;
                    }

                    User? user;
                    if (isLogin) {
                      user = await provider.signInWithEmail(email, password);
                    } else {
                      user = await provider.registerWithEmail(email, password);
                    }

                    if (!ctx.mounted) return;
                    if (user != null) {
                      Navigator.pop(ctx);
                      // Première connexion email → page dédiée de vérification.
                      if (!provider.isEmailVerified && context.mounted) {
                        context.push('/verify-email');
                      }
                    } else {
                      setDialogState(
                        () => dialogError = provider.error ?? 'Échec de la connexion.',
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accentBlue,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(
                    isLogin ? 'Se connecter' : 'S\'inscrire',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () => setDialogState(() {
                  isLogin = !isLogin;
                  dialogError = null;
                }),
                child: Text(
                  isLogin ? 'Pas de compte ? S\'inscrire' : 'Déjà un compte ? Se connecter',
                  style: TextStyle(fontSize: 12, color: AppColors.accentBlue),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annuler', style: TextStyle(color: AppColors.textSecondary)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogoutButton(BuildContext context, FirebaseAuthProvider provider) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        onPressed: provider.isLoading ? null : () => _showLogoutDialog(context, provider),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.error,
          side: BorderSide(color: AppColors.error.withValues(alpha: 0.3)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.logout, size: 20),
            SizedBox(width: 12),
            Text('Se déconnecter', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  void _showLogoutDialog(BuildContext context, FirebaseAuthProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.backgroundCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Se déconnecter', style: TextStyle(color: Colors.white)),
        content: const Text('Êtes-vous sûr de vouloir vous déconnecter ?', style: TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler', style: TextStyle(color: AppColors.textSecondary))),
          TextButton(
            onPressed: () { Navigator.pop(ctx); provider.signOut(); },
            child: const Text('Déconnexion', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }

  // ── Suppression définitive du compte (exigence Google Play) ──

  Widget _buildDeleteAccountButton(BuildContext context, FirebaseAuthProvider provider) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: TextButton.icon(
        onPressed: provider.isLoading ? null : () => _showDeleteAccountDialog(context, provider),
        style: TextButton.styleFrom(
          foregroundColor: AppColors.error.withValues(alpha: 0.8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        icon: const Icon(Icons.delete_outline, size: 18),
        label: const Text(
          'Supprimer mon compte',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  void _showDeleteAccountDialog(BuildContext context, FirebaseAuthProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.backgroundCard,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: AppColors.error, size: 22),
              SizedBox(width: 8),
              Expanded(
                child: Text('Supprimer mon compte', style: TextStyle(color: Colors.white, fontSize: 17)),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Cette action est définitive et irréversible.',
                style: TextStyle(
                  color: AppColors.error,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '• Toutes vos données seront supprimées : profil, '
                    'progression, XP, coins, classements et tournois.\n'
                    '• Votre compte et votre adresse email seront effacés '
                    'de Firebase.\n'
                    '• Si vous changez d\'avis, vous devrez créer un '
                    'nouveau compte.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: 12.5,
                  height: 1.5,
                ),
              ),
              if (provider.error != null) ...[
                const SizedBox(height: 10),
                Text(
                  provider.error!,
                  style: const TextStyle(color: Colors.redAccent, fontSize: 12),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: provider.isLoading ? null : () => Navigator.pop(ctx),
              child: const Text('Annuler', style: TextStyle(color: AppColors.textSecondary)),
            ),
            TextButton(
              onPressed: provider.isLoading
                  ? null
                  : () async {
                      final error = await provider.deleteAccount();
                      if (!ctx.mounted) return;
                      if (error == null) {
                        Navigator.pop(ctx);
                        if (context.mounted) {
                          context.go('/splash');
                        }
                      } else {
                        setDialogState(() {});
                      }
                    },
              child: provider.isLoading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.error),
                    )
                  : const Text('Supprimer', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
  }
}
