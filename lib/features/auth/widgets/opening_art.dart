import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../../../core/theme/app_colors.dart';

/// Bundled vector animation with a static accessible fallback.
class OpeningArt extends StatelessWidget {
  const OpeningArt({
    super.key,
    required this.asset,
    required this.label,
    this.fallback = Icons.task_alt_rounded,
    this.active = true,
  });

  final String asset;
  final String label;
  final IconData fallback;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      image: true,
      label: label,
      child: ExcludeSemantics(
        child: Lottie.asset(
          asset,
          fit: BoxFit.contain,
          animate: active && !reducedMotion,
          repeat: true,
          errorBuilder: (_, _, _) => Center(
            child: Icon(fallback, size: 100, color: AppColors.primary),
          ),
        ),
      ),
    );
  }
}

class TaskFlowWordmark extends StatelessWidget {
  const TaskFlowWordmark({super.key, this.light = false});
  final bool light;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: light
              ? Colors.white.withValues(alpha: 0.12)
              : AppColors.primary,
          borderRadius: BorderRadius.circular(11),
        ),
        child: const Icon(
          Icons.task_alt_rounded,
          color: Colors.white,
          size: 21,
        ),
      ),
      const SizedBox(width: 10),
      Text(
        'TaskFlow',
        style: TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.6,
          color: light ? Colors.white : AppColors.midnight,
        ),
      ),
    ],
  );
}
