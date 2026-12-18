import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localization.dart';
import '../../../models/continent_model.dart';
import '../../../models/country_model.dart';
import '../../../widgets/translated_names.dart';

class ContinentSelectionScreen extends StatelessWidget {
  const ContinentSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalization.of(context);
    return TranslatedNames(
      names: ContinentModel.allContinents.map((c) => c.name).toList(),
      builder: (context, translations) => _buildScaffold(
        context,
        loc,
        translations,
      ),
    );
  }

  Widget _buildScaffold(
    BuildContext context,
    AppLocalization loc,
    Map<String, String> translations,
  ) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(loc.translate('continental_mode')),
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
        child: SafeArea(
          child: Column(
            children: [
              // ── Header premium ──
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.accentBlue.withValues(alpha: 0.2),
                            AppColors.accentBlue.withValues(alpha: 0.06),
                          ],
                        ),
                        border: Border.all(
                          color: AppColors.accentBlue.withValues(alpha: 0.35),
                        ),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.public_rounded,
                            color: AppColors.accentBlue,
                            size: 14,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            loc.translate('travel_world'),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppColors.accentBlue,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      loc.translate('choose_continent'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '7 ${loc.translate('categories_available').split(' ').last}',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white.withValues(alpha: 0.35),
                      ),
                    ),
                  ],
                ),
              ),
              // ── Grille continents ──
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.05,
                  ),
                  itemCount: ContinentModel.allContinents.length,
                  itemBuilder: (context, index) {
                    final continent = ContinentModel.allContinents[index];
                    final countryCount = ContinentalCountries
                        .getCountriesForContinent(continent.id)
                        .length;
                    return _buildContinentCard(
                      context,
                      continent,
                      countryCount,
                      translations,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContinentCard(
    BuildContext context,
    ContinentModel continent,
    int countryCount,
    Map<String, String> translations,
  ) {
    final loc = AppLocalization.of(context);
    return GestureDetector(
      onTap: () =>
          context.push('/continental/countries?continent=${continent.id}'),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              continent.color.withValues(alpha: 0.18),
              continent.color.withValues(alpha: 0.05),
            ],
          ),
          border: Border.all(
            color: continent.color.withValues(alpha: 0.35),
          ),
          boxShadow: [
            BoxShadow(
              color: continent.color.withValues(alpha: 0.12),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Glow décoratif
            Positioned(
              top: -30,
              right: -30,
              child: Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      continent.color.withValues(alpha: 0.2),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            // Emoji flottant
            Positioned(
              top: 14,
              right: 14,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
                child: Text(
                  continent.emoji,
                  style: const TextStyle(fontSize: 26),
                ),
              ),
            ),
            // Contenu
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    translations[continent.name] ?? continent.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: continent.color.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '$countryCount ${loc.translate('countries')}',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ),
                      ),
                      const Spacer(),
                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 12,
                        color: Colors.white.withValues(alpha: 0.3),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
