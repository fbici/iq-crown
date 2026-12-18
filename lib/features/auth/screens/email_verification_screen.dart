import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localization.dart';
import '../providers/firebase_auth_provider.dart';

/// Écran dédié de vérification email par code à 6 chiffres.
/// Affiché après une inscription / connexion email tant que
/// l'adresse n'est pas vérifiée.
class EmailVerificationScreen extends StatefulWidget {
  const EmailVerificationScreen({super.key});

  @override
  State<EmailVerificationScreen> createState() => _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  final _codeController = TextEditingController();
  String? _localError;
  bool _sentOnce = false;
  int _cooldown = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _autoSend());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _autoSend() async {
    if (_sentOnce) return;
    _sentOnce = true;
    final provider = context.read<FirebaseAuthProvider>();
    if (provider.isEmailVerified) {
      if (mounted) context.go('/home');
      return;
    }
    final error = await provider.sendVerificationCode();
    if (error != null && mounted) {
      // Cooldown 429 : ce n'est pas une vraie erreur, juste un délai.
      if (error.contains('Patientez')) {
        final seconds = int.tryParse(
          error.replaceAll(RegExp(r'[^0-9]'), ''),
        );
        _startCooldown(seconds != null && seconds > 0 ? seconds : 60);
      } else {
        setState(() => _localError = error);
      }
    }
  }

  void _startCooldown(int seconds) {
    _timer?.cancel();
    setState(() => _cooldown = seconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_cooldown <= 1) {
        t.cancel();
        setState(() => _cooldown = 0);
      } else {
        setState(() => _cooldown--);
      }
    });
  }

  Future<void> _resend() async {
    if (_cooldown > 0) return;
    setState(() => _localError = null);
    final provider = context.read<FirebaseAuthProvider>();
    final error = await provider.sendVerificationCode();
    if (!mounted) return;
    if (error != null) {
      if (error.contains('Patientez')) {
        final seconds =
            int.tryParse(error.replaceAll(RegExp(r'[^0-9]'), '')) ?? 60;
        _startCooldown(seconds > 0 ? seconds : 60);
      } else {
        setState(() => _localError = error);
      }
    } else {
      _startCooldown(60);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalization.of(context).translate('verify_email_sent_snackbar'),
          ),
          backgroundColor: const Color(0xFF10b981),
        ),
      );
    }
  }

  Future<void> _verify() async {
    final code = _codeController.text.trim();
    if (code.length != 6) {
      setState(
        () => _localError =
            AppLocalization.of(context).translate('verify_email_error_code'),
      );
      return;
    }
    setState(() => _localError = null);
    final provider = context.read<FirebaseAuthProvider>();
    final error = await provider.verifyEmailCode(code);
    if (!mounted) return;
    if (error != null) {
      setState(() => _localError = error);
      _codeController.clear();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalization.of(context).translate('verify_email_success'),
          ),
          backgroundColor: const Color(0xFF10b981),
        ),
      );
      context.go('/home');
    }
  }

  Future<void> _checkLinkVerification() async {
    final provider = context.read<FirebaseAuthProvider>();
    final ok = await provider.refreshEmailVerified();
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalization.of(context).translate('verify_email_success_link'),
          ),
          backgroundColor: const Color(0xFF10b981),
        ),
      );
      context.go('/home');
    } else {
      setState(
        () => _localError = AppLocalization.of(context)
            .translate('verify_email_still_unverified'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FirebaseAuthProvider>();
    final email = provider.email;
    final loc = AppLocalization.of(context);

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
          onPressed: () => context.go('/account'),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 24),
              // Icône
              Container(
                width: 88,
                height: 88,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.gold.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.gold.withValues(alpha: 0.4),
                  ),
                ),
                child: const Icon(
                  Icons.mark_email_read_outlined,
                  size: 44,
                  color: AppColors.gold,
                ),
              ),
              const SizedBox(height: 28),
              Text(
                loc.translate('verify_email_title'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                loc.translate('verify_email_sent_to'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                email.isEmpty
                    ? loc.translate('verify_email_your_address')
                    : email,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.gold,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 36),

              // Champ code
              TextField(
                controller: _codeController,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                maxLength: 6,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                ],
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 16,
                ),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: '••••••',
                  hintStyle: TextStyle(
                    color: Colors.white.withValues(alpha: 0.25),
                    letterSpacing: 16,
                  ),
                  filled: true,
                  fillColor: AppColors.backgroundCard,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: AppColors.gold.withValues(alpha: 0.35),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.gold, width: 2),
                  ),
                ),
                onSubmitted: (_) => _verify(),
              ),

              if (_localError != null || provider.error != null) ...[
                const SizedBox(height: 14),
                Text(
                  _localError ?? provider.error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.redAccent, fontSize: 13),
                ),
              ],

              const SizedBox(height: 28),

              // Bouton vérifier
              SizedBox(
                height: 54,
                child: ElevatedButton(
                  onPressed: provider.isLoading ? null : _verify,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.gold,
                    disabledBackgroundColor:
                        AppColors.gold.withValues(alpha: 0.4),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: provider.isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.black,
                          ),
                        )
                      : Text(
                          loc.translate('verify_email_check'),
                          style: const TextStyle(
                            color: Colors.black,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 18),

              // Renvoyer le code
              TextButton(
                onPressed: _cooldown > 0 || provider.isLoading ? null : _resend,
                child: Text(
                  _cooldown > 0
                      ? loc
                          .translate('verify_email_resend_cooldown')
                          .replaceAll('{s}', '$_cooldown')
                      : loc.translate('verify_email_resend'),
                  style: TextStyle(
                    color: _cooldown > 0
                        ? Colors.white38
                        : AppColors.accentBlue,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

              // J'ai cliqué sur le lien
              TextButton(
                onPressed: provider.isLoading ? null : _checkLinkVerification,
                child: Text(
                  loc.translate('verify_email_link_clicked'),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.45),
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(height: 24),

              Text(
                loc.translate('verify_email_no_mail_hint'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.3),
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
