import 'package:flutter/material.dart';

/// Small reusable coin image widget that scales to icon sizes and provides a fallback.
class CoinIcon extends StatelessWidget {
  final double size;
  final Color? color;

  const CoinIcon({super.key, this.size = 20, this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        'assets/images/coins/dollar.png',
        width: size,
        height: size,
        fit: BoxFit.scaleDown,
        color: color,
        colorBlendMode: BlendMode.srcIn,
        errorBuilder: (context, error, stackTrace) {
          return Icon(
            Icons.monetization_on_rounded,
            size: size,
            color: color ?? Colors.white,
          );
        },
      ),
    );
  }
}

/// Widget billet de dollar — remplace l'icône classique coins.
class CoinBillWidget extends StatelessWidget {
  final double size;
  final String? value;

  const CoinBillWidget({super.key, this.size = 32, this.value});

  @override
  Widget build(BuildContext context) {
    return CoinIcon(size: size);
  }
}

/// Chip billet de dollar avec valeur — pour les stat chips.
class CoinBillChip extends StatelessWidget {
  final String value;
  final double iconSize;
  final double? fontSize;

  const CoinBillChip({super.key, required this.value, this.iconSize = 20, this.fontSize});

  @override
  Widget build(BuildContext context) {
    final computedFontSize = fontSize ?? (iconSize * 0.65);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: iconSize * 0.6, vertical: iconSize * 0.3),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2E7D32), Color(0xFF1B5E20)],
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1B5E20).withValues(alpha: 0.3),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CoinIcon(size: 32),
          SizedBox(width: iconSize * 0.3),
          Text(
            value,
            style: TextStyle(
              fontSize: computedFontSize,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
