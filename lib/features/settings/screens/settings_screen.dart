import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/localization/app_localization.dart';
import '../../auth/providers/firebase_auth_provider.dart';
import '../providers/settings_provider.dart';
import '../../ads/widgets/ad_banner_widget.dart';
import '../../../widgets/design_system/iq_dialog.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _languages = <String, Map<String, String>>{
    'fr': {'name': 'Français', 'flag': '🇫🇷'},
    'en': {'name': 'English', 'flag': '🇬🇧'},
    'es': {'name': 'Español', 'flag': '🇪🇸'},
    'pt': {'name': 'Português', 'flag': '🇧🇷'},
    'zh': {'name': '中文', 'flag': '🇨🇳'},
    'ar': {'name': 'العربية', 'flag': '🇸🇦'},
    'ja': {'name': '日本語', 'flag': '🇯🇵'},
    'ko': {'name': '한국어', 'flag': '🇰🇷'},
    'de': {'name': 'Deutsch', 'flag': '🇩🇪'},
    'hi': {'name': 'हिन्दी', 'flag': '🇮🇳'},
    'ru': {'name': 'Русский', 'flag': '🇷🇺'},
    'sw': {'name': 'Kiswahili', 'flag': '🇰🇪'},
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // ── Fond ambiant ──
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF0C1124), Color(0xFF0A0E21)],
                ),
              ),
            ),
          ),
          Positioned(
            top: -70,
            right: -60,
            child: _glow(240, AppColors.gold.withValues(alpha: 0.10)),
          ),
          Positioned(
            bottom: 140,
            left: -90,
            child: _glow(260, AppColors.accentBlue.withValues(alpha: 0.08)),
          ),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(context),
                Expanded(
                  child: Consumer<SettingsProvider>(
                    builder: (context, settings, _) {
                      final loc = AppLocalization.of(context);
                      return ListView(
                        padding: const EdgeInsets.fromLTRB(
                          AppSizes.md,
                          AppSizes.xs,
                          AppSizes.md,
                          AppSizes.xl,
                        ),
                        children: [
                          _buildUserCard(context),
                          const SizedBox(height: AppSizes.lg),
                          _buildSectionTitle(loc.translate('audio')),
                          _buildCard([
                            _buildSwitchTile(
                              icon: Icons.volume_up_rounded,
                              title: loc.translate('sound_effects'),
                              value: settings.soundEnabled,
                              onChanged: settings.toggleSound,
                              color: AppColors.accentBlue,
                            ),
                            _buildDivider(),
                            _buildSwitchTile(
                              icon: Icons.music_note_rounded,
                              title: loc.translate('background_music'),
                              value: settings.musicEnabled,
                              onChanged: settings.toggleMusic,
                              color: AppColors.accentBlue,
                            ),
                          ]),
                          const SizedBox(height: AppSizes.lg),
                          _buildSectionTitle(loc.translate('notifications')),
                          _buildCard([
                            _buildSwitchTile(
                              icon: Icons.notifications_rounded,
                              title: loc.translate('push_notifications'),
                              value: settings.notificationsEnabled,
                              onChanged: settings.toggleNotifications,
                              color: AppColors.warning,
                            ),
                          ]),
                          const SizedBox(height: AppSizes.lg),
                          _buildSectionTitle(loc.translate('general')),
                          _buildCard([
                            _buildNavTile(
                              icon: Icons.person_rounded,
                              title: loc.translate('my_account'),
                              subtitle: loc.translate('manage_account'),
                              color: AppColors.gold,
                              onTap: () => context.push('/account'),
                            ),
                            _buildDivider(),
                            _buildNavTile(
                              icon: Icons.language_rounded,
                              title: loc.translate('language'),
                              subtitle:
                                  _languages[settings.language]?['name'] ??
                                      'Français',
                              color: AppColors.success,
                              onTap: () =>
                                  _showLanguageSheet(context, settings),
                            ),
                            _buildDivider(),
                            _buildNavTile(
                              icon: Icons.info_outline_rounded,
                              title: loc.translate('about'),
                              subtitle: 'Version 1.0.0',
                              color: AppColors.accentBlue,
                              onTap: () => context.push('/about'),
                            ),
                            _buildDivider(),
                            _buildNavTile(
                              icon: Icons.privacy_tip_rounded,
                              title: loc.translate('privacy_policy'),
                              color: AppColors.textSecondary,
                              onTap: () => context.push('/privacy'),
                            ),
                            _buildDivider(),
                            _buildNavTile(
                              icon: Icons.description_rounded,
                              title: loc.translate('terms_of_use'),
                              color: AppColors.textSecondary,
                              onTap: () => context.push('/terms'),
                            ),
                            _buildDivider(),
                            _buildNavTile(
                              icon: Icons.support_agent_rounded,
                              title: loc.translate('contact_title'),
                              color: AppColors.success,
                              onTap: () => context.push('/contact'),
                            ),
                          ]),
                          const SizedBox(height: AppSizes.lg),
                          const AdBannerWidget(),
                          const SizedBox(height: AppSizes.md),
                          _buildLogoutButton(context),
                          const SizedBox(height: AppSizes.lg),
                          Center(
                            child: Text(
                              'IQ Crown · v1.0.0 · © 2026 Le Studio Viral',
                              style: const TextStyle(
                                fontSize: AppSizes.fontXs,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSizes.md),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Widget _glow(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
      ),
    );
  }

  // ── En-tête ──────────────────────────────────────────────────────
  Widget _buildHeader(BuildContext context) {
    final loc = AppLocalization.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.md,
        AppSizes.sm + 4,
        AppSizes.md,
        AppSizes.sm,
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.gold.withValues(alpha: 0.30),
                  AppColors.gold.withValues(alpha: 0.10),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.gold.withValues(alpha: 0.35),
              ),
            ),
            child: const Icon(
              Icons.settings_rounded,
              color: AppColors.gold,
              size: 22,
            ),
          ),
          const SizedBox(width: AppSizes.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  loc.translate('settings_title'),
                  style: const TextStyle(
                    fontSize: AppSizes.fontXl,
                    fontWeight: FontWeight.w800,
                    color: AppColors.white,
                  ),
                ),
                Text(
                  'IQ Crown · v1.0.0',
                  style: const TextStyle(
                    fontSize: AppSizes.fontSm,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Carte utilisateur ────────────────────────────────────────────
  Widget _buildUserCard(BuildContext context) {
    final auth = context.watch<FirebaseAuthProvider>();
    final user = auth.user;
    final username = (user?.username.isNotEmpty ?? false)
        ? user!.username
        : (auth.firebaseUser?.displayName?.isNotEmpty ?? false)
            ? auth.firebaseUser!.displayName!
            : (auth.firebaseUser?.email ?? '—');
    final email = user?.email ?? auth.firebaseUser?.email ?? '';
    final initials = username.isNotEmpty
        ? username[0].toUpperCase()
        : '?';
    final xp = user?.totalXp ?? 0;
    final coins = user?.coins ?? 0;
    final games = user?.gamesPlayed ?? 0;

    return Container(
      padding: const EdgeInsets.all(AppSizes.md),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.gold.withValues(alpha: 0.12),
            AppColors.backgroundCard.withValues(alpha: 0.9),
            AppColors.accentBlue.withValues(alpha: 0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.28)),
        boxShadow: [
          BoxShadow(
            color: AppColors.gold.withValues(alpha: 0.07),
            blurRadius: 24,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.gold, AppColors.goldDark],
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.gold.withValues(alpha: 0.35),
                  blurRadius: 14,
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Text(
              initials,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: AppColors.background,
              ),
            ),
          ),
          const SizedBox(width: AppSizes.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  username,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: AppSizes.fontLg,
                    fontWeight: FontWeight.w800,
                    color: AppColors.white,
                  ),
                ),
                if (email.isNotEmpty)
                  Text(
                    email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: AppSizes.fontSm,
                      color: AppColors.textSecondary,
                    ),
                  ),
                const SizedBox(height: AppSizes.sm),
                Row(
                  children: [
                    _statChip(
                      icon: Icons.bolt_rounded,
                      label: '$xp',
                      color: AppColors.accentBlue,
                    ),
                    const SizedBox(width: AppSizes.sm),
                    _statChip(
                      icon: Icons.monetization_on_rounded,
                      label: '$coins',
                      color: AppColors.gold,
                    ),
                    const SizedBox(width: AppSizes.sm),
                    _statChip(
                      icon: Icons.sports_esports_rounded,
                      label: '$games',
                      color: AppColors.success,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statChip({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.30)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: AppSizes.fontXs + 1,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // ── Sections / cartes ────────────────────────────────────────────
  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(
        bottom: AppSizes.sm,
        left: AppSizes.xs,
        top: AppSizes.xs,
      ),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 14,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.gold, AppColors.accentBlue],
              ),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: AppSizes.fontSm,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
              letterSpacing: 1.1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.backgroundCard, AppColors.backgroundLight],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.20),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        child: Column(children: children),
      ),
    );
  }

  Widget _buildDivider() {
    return Divider(
      height: 1,
      indent: 72,
      color: Colors.white.withValues(alpha: 0.05),
    );
  }

  Widget _iconChip(IconData icon, Color color) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withValues(alpha: 0.30),
            color.withValues(alpha: 0.10),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.32)),
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }

  // ── Tuile switch ─────────────────────────────────────────────────
  Widget _buildSwitchTile({
    required IconData icon,
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
    required Color color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.md,
        vertical: AppSizes.sm + 2,
      ),
      child: Row(
        children: [
          _iconChip(icon, color),
          const SizedBox(width: AppSizes.md),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: AppSizes.fontMd,
                fontWeight: FontWeight.w600,
                color: AppColors.white,
              ),
            ),
          ),
          _IqSwitch(value: value, onChanged: onChanged, color: color),
        ],
      ),
    );
  }

  // ── Tuile navigation ─────────────────────────────────────────────
  Widget _buildNavTile({
    required IconData icon,
    required String title,
    String? subtitle,
    required Color color,
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSizes.md,
            vertical: AppSizes.sm + 2,
          ),
          child: Row(
            children: [
              _iconChip(icon, color),
              const SizedBox(width: AppSizes.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: AppSizes.fontMd,
                        fontWeight: FontWeight.w600,
                        color: AppColors.white,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: AppSizes.fontSm,
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSizes.sm),
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: AppColors.textMuted,
                  size: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Sheet langue ─────────────────────────────────────────────────
  void _showLanguageSheet(BuildContext context, SettingsProvider settings) {
    final loc = AppLocalization.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          constraints: const BoxConstraints(maxHeight: 520),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.backgroundLight, AppColors.background],
            ),
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppSizes.radiusXl),
            ),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          padding: const EdgeInsets.fromLTRB(
            AppSizes.md,
            AppSizes.sm,
            AppSizes.md,
            AppSizes.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: AppSizes.md),
              Text(
                loc.translate('choose_language'),
                style: const TextStyle(
                  fontSize: AppSizes.fontLg,
                  fontWeight: FontWeight.w800,
                  color: AppColors.white,
                ),
              ),
              const SizedBox(height: AppSizes.md),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: _languages.entries.map((entry) {
                    final isSelected = settings.language == entry.key;
                    return ListTile(
                      dense: true,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: isSelected
                              ? AppColors.gold.withValues(alpha: 0.45)
                              : Colors.transparent,
                        ),
                      ),
                      tileColor: isSelected
                          ? AppColors.gold.withValues(alpha: 0.08)
                          : Colors.transparent,
                      leading: Text(
                        entry.value['flag']!,
                        style: const TextStyle(fontSize: 24),
                      ),
                      title: Text(
                        entry.value['name']!,
                        style: TextStyle(
                          color:
                              isSelected ? AppColors.gold : AppColors.white,
                          fontWeight: isSelected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          fontSize: AppSizes.fontMd,
                        ),
                      ),
                      trailing: isSelected
                          ? const Icon(
                              Icons.check_circle_rounded,
                              color: AppColors.gold,
                            )
                          : null,
                      onTap: () {
                        settings.setLanguage(entry.key);
                        Navigator.pop(ctx);
                      },
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: AppSizes.sm),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.textSecondary,
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: Text(loc.translate('cancel')),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ── Déconnexion ──────────────────────────────────────────────────
  Widget _buildLogoutButton(BuildContext context) {
    final loc = AppLocalization.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        onTap: () {
          IqDialog.show(
            context: context,
            title: loc.translate('logout'),
            message: loc.translate('logout_confirm'),
            primaryAction: loc.translate('logout'),
            secondaryAction: loc.translate('cancel'),
            icon: Icons.logout_rounded,
            iconColor: AppColors.error,
            onPrimaryAction: () async {
              Navigator.pop(context);
              try {
                await context.read<FirebaseAuthProvider>().signOut();
              } catch (e) {
                debugPrint('[Settings] Erreur signOut: $e');
              }
              if (context.mounted) context.go('/splash');
            },
          );
        },
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: AppSizes.md),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppColors.error.withValues(alpha: 0.20),
                AppColors.error.withValues(alpha: 0.07),
              ],
            ),
            borderRadius: BorderRadius.circular(AppSizes.radiusLg),
            border: Border.all(color: AppColors.error.withValues(alpha: 0.40)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.logout_rounded, color: AppColors.error),
              const SizedBox(width: AppSizes.sm),
              Text(
                loc.translate('logout'),
                style: const TextStyle(
                  fontSize: AppSizes.fontMd,
                  fontWeight: FontWeight.w700,
                  color: AppColors.error,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Switch premium animé ───────────────────────────────────────────
class _IqSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  final Color color;

  const _IqSwitch({
    required this.value,
    required this.onChanged,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeInOut,
        width: 48,
        height: 28,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: value
              ? LinearGradient(
                  colors: [color, color.withValues(alpha: 0.65)],
                )
              : null,
          color: value ? null : Colors.white.withValues(alpha: 0.07),
          border: Border.all(
            color: value
                ? color.withValues(alpha: 0.70)
                : Colors.white.withValues(alpha: 0.12),
          ),
          boxShadow: value
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.35),
                    blurRadius: 8,
                  ),
                ]
              : [],
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeInOut,
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.25),
                    blurRadius: 3,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
