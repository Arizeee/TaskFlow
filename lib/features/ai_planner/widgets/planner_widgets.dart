import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/app_badge.dart';
import '../../../shared/widgets/app_card.dart';

/// Keeps forms readable on web without changing the mobile layout.
class PlannerContent extends StatelessWidget {
  const PlannerContent({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        constraints.maxWidth > 760
            ? (constraints.maxWidth - 728) / 2
            : AppSpacing.lg,
        AppSpacing.lg,
        constraints.maxWidth > 760
            ? (constraints.maxWidth - 728) / 2
            : AppSpacing.lg,
        AppSpacing.xxxl * 3,
      ),
      children: children,
    ),
  );
}

class PlannerHero extends StatelessWidget {
  const PlannerHero({super.key, required this.title, required this.subtitle});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.xxl),
    decoration: BoxDecoration(
      color: AppColors.primarySoft,
      borderRadius: AppRadius.card,
      border: Border.all(color: AppColors.primaryLight),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppBadge(
          label: 'AI SMART PLANNER',
          tone: AppBadgeTone.primary,
          leading: Icons.auto_awesome_rounded,
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(title, style: AppTextStyles.headlineMedium),
        const SizedBox(height: AppSpacing.sm),
        Text(
          subtitle,
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        const Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            AppBadge(label: '1. Ceritakan', leading: Icons.edit_outlined),
            AppBadge(label: '2. Tinjau', leading: Icons.fact_check_outlined),
            AppBadge(label: '3. Setujui', leading: Icons.check_circle_outline),
          ],
        ),
      ],
    ),
  );
}

class PlannerSection extends StatelessWidget {
  const PlannerSection({
    super.key,
    required this.title,
    required this.icon,
    required this.children,
    this.subtitle,
  });
  final String title;
  final String? subtitle;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppCard(
    margin: const EdgeInsets.only(bottom: AppSpacing.lg),
    padding: const EdgeInsets.all(AppSpacing.xl),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: AppColors.primary),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(title, style: AppTextStyles.titleMedium)),
          ],
        ),
        if (subtitle != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(subtitle!, style: AppTextStyles.caption),
        ],
        const SizedBox(height: AppSpacing.xl),
        ...children,
      ],
    ),
  );
}

class PlannerNotice extends StatelessWidget {
  const PlannerNotice({super.key, required this.text, this.error = false});
  final String text;
  final bool error;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: AppSpacing.lg),
    padding: const EdgeInsets.all(AppSpacing.lg),
    decoration: BoxDecoration(
      color: error ? AppColors.dangerSoft : AppColors.primarySoft,
      borderRadius: AppRadius.input,
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          error ? Icons.error_outline : Icons.info_outline,
          size: 20,
          color: error ? AppColors.danger : AppColors.primary,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: Text(text, style: AppTextStyles.bodySmall)),
      ],
    ),
  );
}

class PlannerStatus extends StatelessWidget {
  const PlannerStatus({super.key, required this.status});
  final String status;
  @override
  Widget build(BuildContext context) => AppBadge(
    label: switch (status) {
      'approved' => 'Disetujui',
      'rejected' => 'Ditolak',
      _ => 'Draft',
    },
    tone: switch (status) {
      'approved' => AppBadgeTone.success,
      'rejected' => AppBadgeTone.danger,
      _ => AppBadgeTone.warning,
    },
    leading: status == 'approved'
        ? Icons.check_circle_outline
        : Icons.schedule_rounded,
  );
}
