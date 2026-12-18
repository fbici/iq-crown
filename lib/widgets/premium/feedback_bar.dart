import 'package:flutter/material.dart';
import '../../../core/localization/app_localization.dart';

/// Barre de feedback affichée après une réponse.
class FeedbackBar extends StatefulWidget {
  final bool isCorrect;
  final String correctAnswer;
  final String? explanation;
  final VoidCallback? onAnimationComplete;

  const FeedbackBar({
    super.key,
    required this.isCorrect,
    required this.correctAnswer,
    this.explanation,
    this.onAnimationComplete,
  });

  @override
  State<FeedbackBar> createState() => _FeedbackBarState();
}

class _FeedbackBarState extends State<FeedbackBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;
  bool _expanded = false;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    ));

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    ));

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalization.of(context);
    final hasLongExplanation = widget.explanation != null &&
        widget.explanation!.length > 120;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return SlideTransition(
          position: _slideAnimation,
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: child,
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: widget.isCorrect
              ? const Color(0xFF00FF88).withValues(alpha: 0.08)
              : const Color(0xFFFF2D55).withValues(alpha: 0.08),
          border: Border.all(
            color: widget.isCorrect
                ? const Color(0xFF00FF88).withValues(alpha: 0.2)
                : const Color(0xFFFF2D55).withValues(alpha: 0.2),
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.isCorrect ? '✅' : '💡',
              style: const TextStyle(fontSize: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.isCorrect
                        ? loc.translate('good_answer')
                        : '${loc.translate('correct_answer_was')} ${widget.correctAnswer}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: widget.isCorrect
                          ? const Color(0xFF00FF88)
                          : Colors.white,
                    ),
                  ),
                  if (widget.explanation != null &&
                      widget.explanation!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    if (hasLongExplanation && !_expanded)
                      _buildClippedExplanation()
                    else if (hasLongExplanation && _expanded)
                      _buildExpandedExplanation()
                    else
                      Text(
                        widget.explanation!,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.white.withValues(alpha: 0.5),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildClippedExplanation() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 120,
          child: Stack(
            children: [
              // Texte avec défilement
              ShaderMask(
                shaderCallback: (Rect bounds) {
                  return LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white,
                      Colors.white,
                      Colors.white.withValues(alpha: 0.0),
                    ],
                    stops: const [0.0, 0.7, 1.0],
                  ).createShader(bounds);
                },
                child: SingleChildScrollView(
                  controller: _scrollController,
                  physics: const NeverScrollableScrollPhysics(),
                  child: Text(
                    widget.explanation!,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.white.withValues(alpha: 0.5),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        // Lien "Voir plus"
        GestureDetector(
          onTap: () => setState(() => _expanded = true),
          child: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  AppLocalization.of(context).translate('show_more'),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFFFFD700).withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.expand_more,
                  size: 14,
                  color: const Color(0xFFFFD700).withValues(alpha: 0.7),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildExpandedExplanation() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 250),
          child: Scrollbar(
            controller: _scrollController,
            thumbVisibility: true,
            thickness: 3,
            radius: const Radius.circular(2),
            child: SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                widget.explanation!,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.white.withValues(alpha: 0.5),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        GestureDetector(
          onTap: () => setState(() => _expanded = false),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                AppLocalization.of(context).translate('show_less'),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFFFFD700).withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.expand_less,
                size: 14,
                color: const Color(0xFFFFD700).withValues(alpha: 0.7),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
