import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localization.dart';
import '../../../models/continent_model.dart';
import '../../../models/country_model.dart';
import '../../../widgets/translated_names.dart';

class CountrySelectionScreen extends StatelessWidget {
  final String continentId;

  const CountrySelectionScreen({super.key, required this.continentId});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalization.of(context);
    final continent = ContinentModel.allContinents.firstWhere(
      (c) => c.id == continentId,
      orElse: () => ContinentModel.allContinents.first,
    );
    final countries = ContinentalCountries.getCountriesForContinent(continentId);

    return TranslatedNames(
      names: [
        continent.name,
        continent.description,
        ...countries.map((c) => c.name),
      ],
      builder: (context, translations) => _buildScaffold(
        context,
        loc,
        continent,
        countries,
        translations,
      ),
    );
  }

  Widget _buildScaffold(
    BuildContext context,
    AppLocalization loc,
    ContinentModel continent,
    List<CountryModel> countries,
    Map<String, String> translations,
  ) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(translations[continent.name] ?? continent.name),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Row(
                children: [
                  Text(continent.emoji, style: const TextStyle(fontSize: 28)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          translations[continent.description] ??
                              continent.description,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.white.withValues(alpha: 0.3),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Countries list
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: countries.length,
                itemBuilder: (context, index) {
                  final country = countries[index];
                  return _buildCountryCard(context, country, loc, translations);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCountryCard(
    BuildContext context,
    CountryModel country,
    AppLocalization loc,
    Map<String, String> translations,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GestureDetector(
        onTap: () => context.push(
          '/continental/categories?continent=$continentId&country=${country.id}',
        ),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.backgroundCard,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: country.color.withValues(alpha: 0.15),
            ),
          ),
          child: Row(
            children: [
              // Flag
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: country.color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    country.flagEmoji,
                    style: const TextStyle(fontSize: 24),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      translations[country.name] ?? country.name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${country.categoryIds.length} ${loc.translate('categories_available').split(' ').first}',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.3),
                      ),
                    ),
                  ],
                ),
              ),
              // Chevron
              Icon(
                Icons.chevron_right,
                color: Colors.white.withValues(alpha: 0.15),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
