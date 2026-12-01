import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/repositories/category_catalog.dart';
import '../../../shared/widgets/app_badge.dart';
import '../models/task.dart';
import '../providers/tasks_providers.dart';

/// Task row used across the Tasks tab. Tap opens the edit form; the
/// checkbox (or the row itself) toggles completion.
class TaskTile extends StatelessWidget {
  const TaskTile({
    super.key,
    required this.task,
    required this.now,
    required this.onToggle,
    required this.onOpen,
  });

  final Task task;
  final DateTime now;
  final VoidCallback onToggle;
  final VoidCallback onOpen;

  AppBadgeTone get _priorityTone => switch (task.priority) {
    TaskPriority.high => AppBadgeTone.danger,
    TaskPriority.medium => AppBadgeTone.warning,
    TaskPriority.low => AppBadgeTone.neutral,
  };

  @override
  Widget build(BuildContext context) {
    final category = CategoryCatalog.byId(task.categoryId);
    final overdue = task.isOverdue(now);

    return InkWell(
      onTap: onOpen,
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
                      Flexible(
                        child: Text(
                          category.name,
                          style: AppTextStyles.caption,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Icon(
                        Icons.event_outlined,
                        size: 12,
                        color: overdue
                            ? AppColors.danger
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        task.hasDeadline
                            ? formatDueDate(task.dueDate, now: now)
                            : 'Tanpa deadline',
                        style: AppTextStyles.caption.copyWith(
                          color: overdue ? AppColors.danger : null,
                          fontWeight: overdue ? FontWeight.w600 : null,
                        ),
                      ),
                      if (task.hasTime) ...[
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          '· ${formatDueTime(task.dueTime!)}',
                          style: AppTextStyles.caption,
                        ),
                      ],
                      if (overdue) ...[
                        const SizedBox(width: AppSpacing.sm),
                        AppBadge(label: 'Overdue', tone: AppBadgeTone.danger),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            AppBadge(label: task.priority.label, tone: _priorityTone),
            const SizedBox(width: AppSpacing.xs),
            Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: AppColors.textDisabled,
            ),
          ],
        ),
      ),
    );
  }
}
