import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/localization/app_localization.dart';
import '../../../widgets/premium/animated_background.dart';
import '../../../widgets/premium/pressable_scale.dart';

class FirstLaunchScreen extends StatefulWidget {
  const FirstLaunchScreen({super.key});

  @override
  State<FirstLaunchScreen> createState() => _FirstLaunchScreenState();
}

class _FirstLaunchScreenState extends State<FirstLaunchScreen>
    with SingleTickerProviderStateMixin {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  late AnimationController _animController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _logoScale;
  late AnimationController _glowController;
  String? _error;

  static const int _maxNameLength = 20;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.2),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.2, 0.8, curve: Curves.easeOut),
      ),
    );
    _logoScale = CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.0, 0.55, curve: Curves.elasticOut),
    );
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
    _controller.addListener(() {
      if (_error != null) setState(() => _error = null);
    });
    _animController.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    _animController.dispose();
    _glowController.dispose();
    super.dispose();
  }

  void _submit() {
    final loc = AppLocalization.of(context);
    final name = _controller.text.trim();
    if (name.length < 2) {
      setState(() => _error = loc.translate('first_launch_error'));
      return;
    }
    context.push('/first-launch/confirm?name=$name');
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalization.of(context);
    return Scaffold(
      body: AnimatedStarfieldBackground(
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: SlideTransition(
              position: _slideAnimation,
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.xl,
                  vertical: AppSizes.xl,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: MediaQuery.of(context).size.height -
                        MediaQuery.of(context).padding.vertical -
                        AppSizes.xl * 2,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildStepChip(loc.translate('first_launch_step1')),
                      const SizedBox(height: AppSizes.xl),
                      _buildLogo(),
                      const SizedBox(height: AppSizes.xl),
                      Text(
                        loc.translate('first_launch_title'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: AppSizes.fontXxl,
                          fontWeight: FontWeight.w900,
                          color: AppColors.white,
                          height: 1.3,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: AppSizes.sm),
                      Text(
                        loc.translate('first_launch_subtitle'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: AppSizes.fontMd,
                          color: AppColors.white.withValues(alpha: 0.65),
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: AppSizes.xxl),
                      _buildNameField(loc),
                      const SizedBox(height: AppSizes.md),
                      _buildErrorLabel(loc),
                      const SizedBox(height: AppSizes.lg),
                      _buildCta(loc),
                      const SizedBox(height: AppSizes.lg),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.gold.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.auto_awesome, size: 12, color: AppColors.gold),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: AppColors.gold,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    return ScaleTransition(
      scale: _logoScale,
      child: AnimatedBuilder(
        animation: _glowController,
        builder: (context, child) {
          final pulse = 0.30 + 0.20 * _glowController.value;
          return Container(
            width: 116,
            height: 116,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.gold.withValues(alpha: pulse),
                  blurRadius: 40,
                  spreadRadius: 6,
                ),
                BoxShadow(
                  color: AppColors.gold.withValues(alpha: pulse * 0.5),
                  blurRadius: 80,
                  spreadRadius: 14,
                ),
              ],
            ),
            child: child,
          );
        },
        child: Container(
          width: 116,
          height: 116,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [AppColors.gold, AppColors.goldDark],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.25),
              width: 2,
            ),
          ),
          child: ClipOval(
            child: Image.asset(
              'assets/images/logo/app_icon.png',
              width: 116,
              height: 116,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => const Icon(
                Icons.workspace_premium_rounded,
                size: 54,
                color: AppColors.background,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNameField(AppLocalization loc) {
    return AnimatedBuilder(
      animation: _focusNode,
      builder: (context, child) {
        final focused = _focusNode.hasFocus;
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSizes.radiusLg),
            boxShadow: focused
                ? [
                    BoxShadow(
                      color: AppColors.gold.withValues(alpha: 0.25),
                      blurRadius: 24,
                      spreadRadius: 1,
                    ),
                  ]
                : null,
          ),
          child: TextField(
            controller: _controller,
            focusNode: _focusNode,
            autofocus: true,
            textAlign: TextAlign.center,
            maxLength: _maxNameLength,
            style: const TextStyle(
              fontSize: AppSizes.fontXl,
              fontWeight: FontWeight.w700,
              color: AppColors.white,
              letterSpacing: 0.5,
            ),
            decoration: InputDecoration(
              counterText: '',
              hintText: loc.translate('first_launch_hint'),
              hintStyle: TextStyle(
                color: AppColors.white.withValues(alpha: 0.3),
                fontWeight: FontWeight.w500,
              ),
              prefixIcon: Icon(
                Icons.person_rounded,
                color: focused
                    ? AppColors.gold
                    : AppColors.white.withValues(alpha: 0.3),
              ),
              suffixIcon: Padding(
                padding: const EdgeInsets.only(right: 14),
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    '${_controller.text.length}/$_maxNameLength',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: _controller.text.length >= _maxNameLength
                          ? AppColors.warning
                          : AppColors.white.withValues(alpha: 0.35),
                    ),
                  ),
                ),
              ),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.05),
              errorBorder: InputBorder.none,
              focusedErrorBorder: InputBorder.none,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppSizes.radiusLg),
                borderSide: BorderSide(
                  color: Colors.white.withValues(alpha: 0.10),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppSizes.radiusLg),
                borderSide: const BorderSide(color: AppColors.gold, width: 2),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSizes.lg,
                vertical: AppSizes.md,
              ),
            ),
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
          ),
        );
      },
    );
  }

  /// Feedback d'erreur animé (au lieu d'un SnackBar).
  Widget _buildErrorLabel(AppLocalization loc) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: _error == null
          ? const SizedBox(width: double.infinity, height: 0)
          : Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.error.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline,
                      size: 14, color: AppColors.error),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      _error ?? '',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.error,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildCta(AppLocalization loc) {
    return PressableScale(
      onTap: _submit,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 17),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.gold, Color(0xFFFFE082), AppColors.gold],
            stops: [0.0, 0.5, 1.0],
          ),
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          boxShadow: [
            BoxShadow(
              color: AppColors.gold.withValues(alpha: 0.40),
              blurRadius: 26,
              offset: const Offset(0, 8),
            ),
            BoxShadow(
              color: AppColors.gold.withValues(alpha: 0.18),
              blurRadius: 48,
              offset: const Offset(0, 16),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              loc.translate('first_launch_cta'),
              style: const TextStyle(
                fontSize: AppSizes.fontLg,
                fontWeight: FontWeight.w900,
                color: AppColors.background,
                letterSpacing: 0.4,
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.arrow_forward_rounded,
                size: 20, color: AppColors.background),
          ],
        ),
      ),
    );
  }
}
