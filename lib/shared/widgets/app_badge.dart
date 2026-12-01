import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimens.dart';
import '../../core/theme/app_typography.dart';

/// Visual tone of an [AppBadge], mapped to soft background + strong text.
enum AppBadgeTone { neutral, primary, success, warning, danger }

/// Small pill label used for task priority and status
/// (e.g. "High", "In Progress", "Completed").
class AppBadge extends StatelessWidget {
  const AppBadge({
    super.key,
    required this.label,
    this.tone = AppBadgeTone.neutral,
    this.leading,
  });

  final String label;
  final AppBadgeTone tone;

  /// Optional small icon rendered before the label.
  final IconData? leading;

  static Color _background(AppBadgeTone tone) => switch (tone) {
    AppBadgeTone.neutral => AppColors.borderLight,
    AppBadgeTone.primary => AppColors.primarySoft,
    AppBadgeTone.success => AppColors.successSoft,
    AppBadgeTone.warning => AppColors.warningSoft,
    AppBadgeTone.danger => AppColors.dangerSoft,
  };

  static Color _foreground(AppBadgeTone tone) => switch (tone) {
    AppBadgeTone.neutral => AppColors.textSecondary,
    AppBadgeTone.primary => AppColors.primaryDark,
    AppBadgeTone.success => const Color(0xFF15803D),
    AppBadgeTone.warning => const Color(0xFFB45309),
    AppBadgeTone.danger => const Color(0xFFB91C1C),
  };

  @override
  Widget build(BuildContext context) {
    final Color fg = _foreground(tone);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: _background(tone),
        borderRadius: AppRadius.pill,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[
            Icon(leading, size: 13, color: fg),
            const SizedBox(width: AppSpacing.xs),
          ],
          Text(
            label,
            style: AppTextStyles.labelMedium.copyWith(
              color: fg,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
