import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localization.dart';
import '../../../widgets/premium/gold_glass_button.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalization.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(loc.translate('about')),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => context.pop(),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0C1124), AppColors.background],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const SizedBox(height: 16),
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.gold.withValues(alpha: 0.3),
                      blurRadius: 30,
                      spreadRadius: 4,
                    ),
                  ],
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/images/logo/app_icon.png',
                    width: 90,
                    height: 90,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'IQ Crown',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  color: AppColors.gold,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Version 1.0.0',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary.withValues(alpha: 0.6),
                ),
              ),
              const SizedBox(height: 30),

              _buildSection(loc.translate('game_idea'), [
                loc.translate('about_idea_p1'),
                loc.translate('about_idea_p2'),
              ]),

              _buildSection(loc.translate('how_it_works'), []),
              _buildModeCard(
                icon: Icons.quiz_rounded,
                title: loc.translate('about_mode_quick_title'),
                color: AppColors.gold,
                description: loc.translate('about_mode_quick_desc'),
              ),
              _buildModeCard(
                icon: Icons.monetization_on_rounded,
                title: loc.translate('about_mode_millionaire_title'),
                color: AppColors.accentBlue,
                description: loc.translate('about_mode_millionaire_desc'),
              ),
              _buildModeCard(
                icon: Icons.calendar_today_rounded,
                title: loc.translate('about_mode_daily_title'),
                color: const Color(0xFF2B4BC9),
                description: loc.translate('about_mode_daily_desc'),
              ),
              _buildModeCard(
                icon: Icons.public_rounded,
                title: loc.translate('about_mode_continental_title'),
                color: AppColors.success,
                description: loc.translate('about_mode_continental_desc'),
              ),

              _buildSection(loc.translate('progression_system'), [
                loc.translate('about_prog_xp'),
                '',
                loc.translate('about_prog_leagues'),
                '',
                loc.translate('about_prog_levels'),
                '',
                loc.translate('about_prog_coins'),
                '',
                loc.translate('about_prog_streak'),
                '',
                loc.translate('about_prog_achievements'),
              ]),

              _buildSection(loc.translate('shop'), [
                loc.translate('about_shop_intro'),
                '',
                loc.translate('about_shop_avatars'),
                '',
                loc.translate('about_shop_frames'),
                '',
                loc.translate('about_shop_luxury'),
              ]),

              _buildSection(loc.translate('tournaments'), [
                loc.translate('about_tour_intro'),
                '',
                loc.translate('about_tour_statuses'),
                '',
                loc.translate('about_tour_rules'),
              ]),

              _buildSection(loc.translate('leaderboard'), [
                loc.translate('about_rank_p1'),
                loc.translate('about_rank_p2'),
              ]),

              _buildSection(loc.translate('achievements'), [
                loc.translate('about_ach_intro'),
                '',
                loc.translate('about_ach_list'),
              ]),

              _buildSection(loc.translate('multilingual'), [
                loc.translate('about_ml_p1'),
                loc.translate('about_ml_p2'),
                loc.translate('about_ml_p3'),
              ]),

              _buildSection(loc.translate('notifications'), [
                loc.translate('about_notif_p1'),
                loc.translate('about_notif_p2'),
              ]),

              _buildSection(loc.translate('privacy_conditions'), [
                loc.translate('about_priv_p1'),
                loc.translate('about_priv_p2'),
              ]),
              const SizedBox(height: 24),

              GoldGlassButton(
                icon: Icons.person_rounded,
                label: loc.translate('discover_creator'),
                onTap: () => context.push('/creator'),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  _buildTag(loc.translate('continental_mode'), AppColors.accentBlue),
                  _buildTag(loc.translate('quiz_quotidien'), const Color(0xFF2B4BC9)),
                  _buildTag(loc.translate('leaderboard'), AppColors.gold),
                  _buildTag(loc.translate('achievements'), AppColors.success),
                  _buildTag(loc.translate('multilingual'), AppColors.warning),
                  _buildTag(loc.translate('tournaments'), AppColors.accentBlue),
                  _buildTag(loc.translate('shop'), AppColors.gold),
                ],
              ),
              const SizedBox(height: 30),
              Text(
                loc.translate('copyright'),
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSection(String title, List<String> paragraphs) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 3,
              height: 16,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.gold, AppColors.accentBlue],
                ),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.white,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...paragraphs.map((p) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            p,
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.6,
            ),
          ),
        )),
      ],
    );
  }

  Widget _buildModeCard({
    required IconData icon,
    required String title,
    required Color color,
    required String description,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.15)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTag(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        border: Border.all(color: color.withValues(alpha: 0.2)),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
