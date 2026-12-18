import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localization.dart';
import '../../../models/country_model.dart';
import '../../../widgets/translated_names.dart';

class ContinentalCategoryScreen extends StatelessWidget {
  final String continentId;
  final String countryId;

  const ContinentalCategoryScreen({
    super.key,
    required this.continentId,
    required this.countryId,
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalization.of(context);
    final country = ContinentalCountries.getCountryById(countryId);
    final categories = ContinentalCategories.getCategoriesForCountry(countryId);

    return TranslatedNames(
      names: [
        if (country != null) country.name,
        ...categories.map((c) => c.name),
      ],
      builder: (context, translations) => _buildScaffold(
        context,
        loc,
        country,
        categories,
        translations,
      ),
    );
  }

  Widget _buildScaffold(
    BuildContext context,
    AppLocalization loc,
    CountryModel? country,
    List<ContinentalCategory> categories,
    Map<String, String> translations,
  ) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          country != null
              ? (translations[country.name] ?? country.name)
              : '',
        ),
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
                  Text(country?.flagEmoji ?? '', style: const TextStyle(fontSize: 28)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${categories.length} ${loc.translate('categories_available')}',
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
            // Categories grid
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.3,
                ),
                itemCount: categories.length,
                itemBuilder: (context, index) {
                  final category = categories[index];
                  return _buildCategoryCard(context, category, translations);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryCard(
    BuildContext context,
    ContinentalCategory category,
    Map<String, String> translations,
  ) {
    return GestureDetector(
      onTap: () => context.push(
        '/continental/quiz?continent=$continentId&country=$countryId&category=${category.id}',
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        decoration: BoxDecoration(
          color: category.color.withValues(alpha: 0.07),
          border: Border.all(
            color: category.color.withValues(alpha: 0.18),
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Stack(
          children: [
            // Glow
            Positioned(
              top: -20,
              right: -20,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: category.color.withValues(alpha: 0.04),
                ),
              ),
            ),
            // Content
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    category.icon,
                    color: category.color,
                    size: 28,
                  ),
                  const Spacer(),
                  Text(
                    translations[category.name] ?? category.name,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    AppLocalization.of(context).translate('questions_available'),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.3),
                    ),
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
