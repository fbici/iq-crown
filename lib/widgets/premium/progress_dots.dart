import 'package:flutter/material.dart';

/// État d'un point de progression.
enum DotState { upcoming, current, correct, wrong, skipped }

/// Ligne de points de progression pour le quiz premium.
class ProgressDots extends StatelessWidget {
  final int totalQuestions;
  final int currentIndex;
  final List<DotState> states;

  const ProgressDots({
    super.key,
    required this.totalQuestions,
    required this.currentIndex,
    this.states = const [],
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(totalQuestions, (index) {
        final state = index < states.length ? states[index] : _getDefaultState(index);
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: _buildDot(state),
        );
      }),
    );
  }

  DotState _getDefaultState(int index) {
    if (index < currentIndex) return DotState.upcoming;
    if (index == currentIndex) return DotState.current;
    return DotState.upcoming;
  }

  Widget _buildDot(DotState state) {
    final color = switch (state) {
      DotState.current => const Color(0xFF00D4FF),
      DotState.correct => const Color(0xFF00FF88),
      DotState.wrong => const Color(0xFFFF2D55),
      DotState.skipped => const Color(0xFFF59E0B),
      DotState.upcoming => Colors.white.withValues(alpha: 0.09),
    };

    final size = switch (state) {
      DotState.current => const Size(20, 3),
      _ => const Size(8, 3),
    };

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: size.width,
      height: size.height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(2),
        boxShadow: state == DotState.current
            ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.5),
                  blurRadius: 5,
                  spreadRadius: 0,
                ),
              ]
            : null,
      ),
    );
  }
}
