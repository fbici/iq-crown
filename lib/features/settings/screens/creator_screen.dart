import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localization.dart';

class CreatorScreen extends StatelessWidget {
  const CreatorScreen({super.key});

  /// Photo du créateur : affichée en bonne résolution, cliquable pour
  /// l'afficher en plein écran (toute sa forme).
  static const String _photoPath = 'assets/images/logo/pdg.png';

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalization.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(loc.translate('creator_title')),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 8),
            // ── Photo du créateur (plein écran au tap) ──
            GestureDetector(
              onTap: () => _showFullScreenPhoto(context),
              child: Container(
                width: double.infinity,
                height: 220,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppColors.gold.withValues(alpha: 0.55),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.gold.withValues(alpha: 0.22),
                      blurRadius: 30,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        _photoPath,
                        fit: BoxFit.cover,
                        alignment: const Alignment(0.42, -0.1),
                        errorBuilder: (context, error, stackTrace) =>
                            const Center(
                          child: Icon(Icons.person,
                              size: 72, color: AppColors.gold),
                        ),
                      ),
                      // Voile + indication de zoom.
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withValues(alpha: 0.75),
                              ],
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.zoom_out_map,
                                  size: 14, color: Colors.white70),
                              const SizedBox(width: 6),
                              Text(
                                loc.translate('creator_zoom_hint'),
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.white70,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'SALAOU Souleyman',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: AppColors.white,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              loc.translate('creator_role'),
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.gold,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 26),
            _buildSection(loc.translate('about'), [
              loc.translate('creator_about_p1'),
              loc.translate('creator_about_p2'),
              loc.translate('creator_about_p3'),
            ]),
            const SizedBox(height: 20),
            _buildSection(loc.translate('creator_skills'), [
              // ── Front-end ──
              loc.translate('creator_skills_fe'),
              loc.translate('creator_skill_flutter'),
              loc.translate('creator_skill_react'),
              loc.translate('creator_skill_angular'),
              loc.translate('creator_skill_uiux'),
              '',
              // ── Back-end ──
              loc.translate('creator_skills_be'),
              loc.translate('creator_skill_firebase'),
              loc.translate('creator_skill_api'),
              loc.translate('creator_skill_db'),
              loc.translate('creator_skill_java'),
              '',
              // ── Création de contenu ──
              loc.translate('creator_skills_content'),
              loc.translate('creator_skill_social'),
              loc.translate('creator_skill_ai'),
              loc.translate('creator_skill_video'),
              loc.translate('creator_skill_ebooks'),
            ]),
            const SizedBox(height: 20),
            _buildSection(loc.translate('brand'), [
              loc.translate('creator_brand_desc'),
            ]),
            const SizedBox(height: 20),
            // ── Contact ──
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.gold.withValues(alpha: 0.12),
                    AppColors.accentBlue.withValues(alpha: 0.10),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.gold.withValues(alpha: 0.30),
                ),
              ),
              child: Column(
                children: [
                  Text(
                    loc.translate('creator_contact'),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.mail_rounded,
                          size: 16, color: AppColors.gold),
                      SizedBox(width: 8),
                      Text(
                        'lestudioviral@gmail.com',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.gold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // Tags
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                _buildTag('Flutter', AppColors.accentBlue),
                _buildTag('React', const Color(0xFF61DAFB)),
                _buildTag('Angular', const Color(0xFFDD0031)),
                _buildTag('Firebase', const Color(0xFFFF6F00)),
                _buildTag('APIs', AppColors.success),
                _buildTag(loc.translate('tag_ai'), const Color(0xFF2B4BC9)),
                _buildTag(loc.translate('tag_video'), AppColors.warning),
                _buildTag('Ebooks', const Color(0xFFEC4899)),
                _buildTag('Java', const Color(0xFF5382A1)),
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
    );
  }

  /// Visionneuse plein écran : toute la photo, zoom tactile possible.
  void _showFullScreenPhoto(BuildContext context) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: '',
      barrierColor: Colors.black87,
      transitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (context, animation, secondaryAnimation) {
        return GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: Stack(
              children: [
                Center(
                  child: InteractiveViewer(
                    minScale: 0.5,
                    maxScale: 4.0,
                    child: Image.asset(
                      _photoPath,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) =>
                          const Icon(Icons.person,
                              size: 96, color: AppColors.gold),
                    ),
                  ),
                ),
                Positioned(
                  top: MediaQuery.of(context).padding.top + 16,
                  right: 16,
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.12),
                      ),
                      child: const Icon(Icons.close,
                          color: Colors.white, size: 22),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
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
                  color: p.endsWith(':')
                      ? AppColors.white.withValues(alpha: 0.9)
                      : AppColors.textSecondary,
                  height: 1.6,
                  fontWeight: p.endsWith(':')
                      ? FontWeight.w700
                      : FontWeight.normal,
                ),
              ),
            )),
      ],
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
