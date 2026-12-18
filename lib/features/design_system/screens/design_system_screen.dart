import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../widgets/design_system/design_system.dart';
import '../../../widgets/app_button.dart';

class DesignSystemScreen extends StatelessWidget {
  const DesignSystemScreen({super.key});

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
        title: const Text(
          'Design System',
          style: TextStyle(color: AppColors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSizes.space16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildColorsSection(),
            const SizedBox(height: AppSizes.space24),
            _buildTypographySection(),
            const SizedBox(height: AppSizes.space24),
            _buildSpacingSection(),
            const SizedBox(height: AppSizes.space24),
            _buildCardsSection(),
            const SizedBox(height: AppSizes.space24),
            _buildButtonsSection(),
            const SizedBox(height: AppSizes.space24),
            _buildProgressSection(),
            const SizedBox(height: AppSizes.space24),
            _buildStatTilesSection(),
            const SizedBox(height: AppSizes.space24),
            _buildDialogSection(context),
          ],
        ),
      ),
    );
  }

  Widget _buildColorsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const IqHeader(
          title: 'Couleurs',
          icon: Icons.palette,
        ),
        const SizedBox(height: AppSizes.space16),
        Wrap(
          spacing: AppSizes.space8,
          runSpacing: AppSizes.space8,
          children: [
            _colorChip('Background', AppColors.background),
            _colorChip('Card', AppColors.backgroundCard),
            _colorChip('Gold', AppColors.gold),
            _colorChip('Blue', AppColors.accentBlue),
            _colorChip('Success', AppColors.success),
            _colorChip('Error', AppColors.error),
            _colorChip('Warning', AppColors.warning),
            _colorChip('Text Primary', AppColors.textPrimary),
            _colorChip('Text Secondary', AppColors.textSecondary),
          ],
        ),
      ],
    );
  }

  Widget _colorChip(String label, Color color) {
    return Container(
      width: 80,
      padding: const EdgeInsets.all(AppSizes.space8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppSizes.radiusSm),
        border: Border.all(
          color: AppColors.textMuted.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: AppSizes.fontXs,
              color: color.computeLuminance() > 0.5 ? AppColors.background : AppColors.white,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildTypographySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const IqHeader(
          title: 'Typographie',
          icon: Icons.text_fields,
        ),
        const SizedBox(height: AppSizes.space16),
        IqCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Display (48)', style: TextStyle(fontSize: AppSizes.fontDisplay, fontWeight: FontWeight.bold, color: AppColors.white)),
              const SizedBox(height: AppSizes.space8),
              Text('XXL (32)', style: TextStyle(fontSize: AppSizes.fontXxl, fontWeight: FontWeight.bold, color: AppColors.white)),
              const SizedBox(height: AppSizes.space8),
              Text('XL (24)', style: TextStyle(fontSize: AppSizes.fontXl, fontWeight: FontWeight.bold, color: AppColors.white)),
              const SizedBox(height: AppSizes.space8),
              Text('LG (18)', style: TextStyle(fontSize: AppSizes.fontLg, fontWeight: FontWeight.bold, color: AppColors.white)),
              const SizedBox(height: AppSizes.space8),
              Text('MD (14)', style: TextStyle(fontSize: AppSizes.fontMd, color: AppColors.textSecondary)),
              const SizedBox(height: AppSizes.space8),
              Text('SM (12)', style: TextStyle(fontSize: AppSizes.fontSm, color: AppColors.textSecondary)),
              const SizedBox(height: AppSizes.space8),
              Text('XS (10)', style: TextStyle(fontSize: AppSizes.fontXs, color: AppColors.textMuted)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSpacingSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const IqHeader(
          title: 'Espacement',
          icon: Icons.space_bar,
        ),
        const SizedBox(height: AppSizes.space16),
        IqCard(
          child: Column(
            children: [
              _spacingRow('4px', AppSizes.space4),
              _spacingRow('8px', AppSizes.space8),
              _spacingRow('12px', AppSizes.space12),
              _spacingRow('16px', AppSizes.space16),
              _spacingRow('24px', AppSizes.space24),
              _spacingRow('32px', AppSizes.space32),
            ],
          ),
        ),
      ],
    );
  }

  Widget _spacingRow(String label, double size) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.space8),
      child: Row(
        children: [
          SizedBox(
            width: 50,
            child: Text(label, style: const TextStyle(fontSize: AppSizes.fontSm, color: AppColors.textSecondary)),
          ),
          Container(
            width: size,
            height: 20,
            decoration: BoxDecoration(
              color: AppColors.accentBlue,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const IqHeader(
          title: 'Cartes',
          icon: Icons.credit_card,
        ),
        const SizedBox(height: AppSizes.space16),
        IqCard(
          child: const Text('Carte standard', style: TextStyle(color: AppColors.white)),
        ),
        IqCard(
          showBorder: true,
          borderColor: AppColors.gold,
          child: const Text('Carte avec bordure dorée', style: TextStyle(color: AppColors.white)),
        ),
        IqCard(
          backgroundColor: AppColors.accentBlue.withValues(alpha: 0.2),
          child: const Text('Carte colorée', style: TextStyle(color: AppColors.white)),
        ),
      ],
    );
  }

  Widget _buildButtonsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const IqHeader(
          title: 'Boutons',
          icon: Icons.smart_button,
        ),
        const SizedBox(height: AppSizes.space16),
        AppButton(
          label: 'Bouton Principal',
          onPressed: () {},
          type: AppButtonType.filled,
        ),
        const SizedBox(height: AppSizes.space8),
        AppButton(
          label: 'Bouton Secondaire',
          onPressed: () {},
          type: AppButtonType.outlined,
        ),
        const SizedBox(height: AppSizes.space8),
        AppButton(
          label: 'Bouton Texte',
          onPressed: () {},
          type: AppButtonType.text,
        ),
        const SizedBox(height: AppSizes.space8),
        AppButton(
          label: 'Chargement',
          onPressed: () {},
          isLoading: true,
        ),
      ],
    );
  }

  Widget _buildProgressSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const IqHeader(
          title: 'Barres de progression',
          icon: Icons.linear_scale,
        ),
        const SizedBox(height: AppSizes.space16),
        IqCard(
          child: Column(
            children: [
              const IqProgressBar(value: 0.25, label: 'Progression', valueText: '25%'),
              const SizedBox(height: AppSizes.space16),
              const IqProgressBar(value: 0.5, valueColor: AppColors.success),
              const SizedBox(height: AppSizes.space16),
              const IqProgressBar(value: 0.75, valueColor: AppColors.warning),
              const SizedBox(height: AppSizes.space16),
              const IqProgressBar(value: 1.0, valueColor: AppColors.gold),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatTilesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const IqHeader(
          title: 'Tuiles de stats',
          icon: Icons.analytics,
        ),
        const SizedBox(height: AppSizes.space16),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: AppSizes.space8,
          crossAxisSpacing: AppSizes.space8,
          childAspectRatio: 1.2,
          children: const [
            IqStatTile(icon: Icons.star, value: '1250', label: 'XP Total', color: AppColors.gold),
            IqStatTile(icon: Icons.monetization_on_rounded, value: '450', label: 'Coins', color: AppColors.warning),
            IqStatTile(icon: Icons.quiz, value: '28', label: 'Parties', color: AppColors.accentBlue),
            IqStatTile(icon: Icons.check_circle, value: '85%', label: 'Précision', color: AppColors.success),
          ],
        ),
      ],
    );
  }

  Widget _buildDialogSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const IqHeader(
          title: 'Dialogues',
          icon: Icons.chat_bubble,
        ),
        const SizedBox(height: AppSizes.space16),
        AppButton(
          label: 'Afficher Dialogue',
          onPressed: () => IqDialog.show(
            context: context,
            title: 'Titre du dialogue',
            message: 'Ceci est un exemple de dialogue du Design System IQ Crown.',
            icon: Icons.info,
            primaryAction: 'Compris',
          ),
          type: AppButtonType.outlined,
        ),
      ],
    );
  }
}
