import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/repositories/category_catalog.dart';
import '../../../shared/widgets/app_badge.dart';
import '../../tasks/models/task.dart';
import '../../tasks/providers/tasks_providers.dart';

/// A task row inside the dashboard "Today's Tasks" card. Tapping the row or
/// the checkbox toggles completion through the task repository.
class TodayTaskTile extends StatelessWidget {
  const TodayTaskTile({super.key, required this.task, required this.onToggle});

  final Task task;
  final VoidCallback onToggle;

  AppBadgeTone get _priorityTone => switch (task.priority) {
    TaskPriority.high => AppBadgeTone.danger,
    TaskPriority.medium => AppBadgeTone.warning,
    TaskPriority.low => AppBadgeTone.neutral,
  };

  @override
  Widget build(BuildContext context) {
    final category = CategoryCatalog.byId(task.categoryId);

    return InkWell(
      onTap: onToggle,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: Checkbox(value: task.isDone, onChanged: (_) => onToggle()),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    style: task.isDone
                        ? AppTextStyles.titleMedium.copyWith(
                            color: AppColors.textDisabled,
                            decoration: TextDecoration.lineThrough,
                          )
                        : AppTextStyles.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: category.color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(category.name, style: AppTextStyles.caption),
                      if (task.hasTime) ...[
                        const SizedBox(width: AppSpacing.sm),
                        Icon(
                          Icons.schedule_rounded,
                          size: 12,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          formatDueTime(task.dueTime!),
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            AppBadge(label: task.priority.label, tone: _priorityTone),
          ],
        ),
      ),
    );
  }
}
