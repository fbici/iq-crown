import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/localization/app_localization.dart';
import '../../../core/services/sound_service.dart';
import '../../../models/category_model.dart';
import '../../../repositories/category_repository.dart';
import '../../../widgets/translated_names.dart';

class CategorySelectionScreen extends StatefulWidget {
  const CategorySelectionScreen({super.key});

  @override
  State<CategorySelectionScreen> createState() => _CategorySelectionScreenState();
}

class _CategorySelectionScreenState extends State<CategorySelectionScreen> {
  List<CategoryModel> _categories = [];
  bool _isLoading = true;
  String? _selectedCategory;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final repo = context.read<CategoryRepository>();
      final categories = await repo.getAllCategories();
      setState(() {
        _categories = categories;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('[CategorySelectionScreen] Erreur _loadCategories: $e');
      setState(() {
        _error = 'error_loading_categories';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: AppColors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          AppLocalization.of(context).translate('choose_category'),
          style: const TextStyle(color: AppColors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.gold))
          : _error != null
              ? _buildError()
              : _buildBody(),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, color: AppColors.error, size: 48),
          const SizedBox(height: AppSizes.md),
          Text(
            AppLocalization.of(context).translate(_error!),
            style: const TextStyle(color: AppColors.white, fontSize: AppSizes.fontLg),
          ),
          const SizedBox(height: AppSizes.lg),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _isLoading = true;
                _error = null;
              });
              _loadCategories();
            },
            child: Text(AppLocalization.of(context).translate('retry')),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    return TranslatedNames(
      names: _categories.map((c) => c.name).toList(),
      builder: (context, translations) => Column(
        children: [
          _buildHeader(),
          Expanded(child: _buildCategoryList(translations)),
          _buildStartButton(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return const SizedBox.shrink();
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: AppColors.accentBlue, size: 24),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: AppSizes.fontXl,
            fontWeight: FontWeight.bold,
            color: AppColors.accentBlue,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: AppSizes.fontSm,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryList(Map<String, String> translations) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.md),
      itemCount: _categories.length,
      itemBuilder: (context, index) {
        final category = _categories[index];
        final isSelected = _selectedCategory == category.id;
        return _buildCategoryCard(category, isSelected, translations);
      },
    );
  }

  Widget _buildCategoryCard(
    CategoryModel category,
    bool isSelected,
    Map<String, String> translations,
  ) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedCategory = category.id;
        });
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSizes.sm),
        padding: const EdgeInsets.all(AppSizes.md),
        decoration: BoxDecoration(
          color: isSelected
              ? category.color.withValues(alpha: 0.15)
              : AppColors.backgroundCard,
          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          border: Border.all(
            color: isSelected
                ? category.color.withValues(alpha: 0.5)
                : AppColors.textMuted.withValues(alpha: 0.2),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: category.color.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(AppSizes.radiusSm),
              ),
              child: Icon(category.icon, color: category.color, size: 24),
            ),
            const SizedBox(width: AppSizes.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    translations[category.name] ?? category.name,
                    style: TextStyle(
                      fontSize: AppSizes.fontMd,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? category.color : AppColors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${category.questionCount} ${AppLocalization.of(context).translate('questions').toLowerCase()}',
                    style: const TextStyle(
                      fontSize: AppSizes.fontSm,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Icon(Icons.check_circle, color: category.color, size: 24)
            else
              Icon(Icons.chevron_right, color: AppColors.textMuted, size: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildStartButton() {
    return Container(
      padding: const EdgeInsets.all(AppSizes.md),
      child: GestureDetector(
        onTap: _selectedCategory == null
            ? null
            : () {
                SoundService().playClick();
                context.push('/quiz?category=$_selectedCategory');
              },
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: AppSizes.md),
          decoration: BoxDecoration(
            gradient: _selectedCategory != null
                ? const LinearGradient(colors: [AppColors.accentBlue, Color(0xFF357ABD)])
                : null,
            color: _selectedCategory == null ? AppColors.textMuted.withValues(alpha: 0.3) : null,
            borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          ),
            child: Center(
              child: Text(
                AppLocalization.of(context).translate('start_quiz'),
              style: TextStyle(
                fontSize: AppSizes.fontLg,
                fontWeight: FontWeight.bold,
                color: _selectedCategory != null ? AppColors.white : AppColors.textMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
