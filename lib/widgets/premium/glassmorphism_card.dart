import 'dart:ui';
import 'package:flutter/material.dart';

/// Carte glassmorphism pour les questions du quiz premium.
class GlassmorphismCard extends StatelessWidget {
  final String? categoryLabel;
  final String? categoryBadge;
  final Widget child;
  final Color accentColor;
  final Color borderColor;
  final String? watermarkNumber;

  const GlassmorphismCard({
    super.key,
    this.categoryLabel,
    this.categoryBadge,
    required this.child,
    this.accentColor = const Color(0xFF00D4FF),
    this.borderColor = const Color(0xFF00B4FF),
    this.watermarkNumber,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: const Color(0xFF001646).withValues(alpha: 0.55),
            border: Border.all(
              color: borderColor.withValues(alpha: 0.2),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0032A0).withValues(alpha: 0.18),
                blurRadius: 40,
                spreadRadius: 0,
              ),
            ],
          ),
          child: Stack(
            children: [
              // Accent left line
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 3,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(20),
                      bottomLeft: Radius.circular(20),
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [accentColor, const Color(0xFF4169E1)],
                    ),
                  ),
                ),
              ),
              // Watermark number
              if (watermarkNumber != null)
                Positioned(
                  right: -8,
                  bottom: -18,
                  child: Text(
                    watermarkNumber!,
                    style: TextStyle(
                      fontSize: 88,
                      fontWeight: FontWeight.w900,
                      color: accentColor.withValues(alpha: 0.04),
                      height: 1,
                    ),
                  ),
                ),
              // Inner glow
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: RadialGradient(
                      center: Alignment.bottomCenter,
                      radius: 1.0,
                      colors: [
                        const Color(0xFF001E64).withValues(alpha: 0.1),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              // Content
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (categoryLabel != null) ...[
                      _buildCategoryBadge(),
                      const SizedBox(height: 10),
                    ],
                    child,
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.08),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.18),
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (categoryBadge != null) ...[
            Text(
              categoryBadge!,
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: accentColor,
                letterSpacing: 0.4,
              ),
            ),
            const SizedBox(width: 4),
          ],
          Text(
            categoryLabel!,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: accentColor,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}
