import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/repositories/category_catalog.dart';
import '../../../shared/widgets/app_badge.dart';
import '../models/task.dart';
import '../providers/tasks_providers.dart';

/// Task row used across the Tasks tab. Tap opens the edit form; the
/// checkbox toggles completion; tapping the row opens the edit form.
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
    TaskPriority.low => AppBadgeTone.success,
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
            Container(
              width: 3,
              height: 42,
              decoration: BoxDecoration(
                color: category.color,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 40,
              height: 44,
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
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        category.name,
                        style: AppTextStyles.caption.copyWith(
                          color: category.color,
                        ),
                      ),
                      Text(
                        task.hasDeadline
                            ? formatDueDate(task.dueDate, now: now)
                            : 'Tanpa deadline',
                        style: AppTextStyles.caption.copyWith(
                          color: overdue ? AppColors.danger : null,
                        ),
                      ),
                      if (task.hasTime)
                        Text(
                          formatDueTime(task.dueTime!),
                          style: AppTextStyles.caption,
                        ),
                      if (overdue)
                        const AppBadge(
                          label: 'Overdue',
                          tone: AppBadgeTone.danger,
                        ),
                      AppBadge(label: task.priority.label, tone: _priorityTone),
                      if (task.apiStatus == 'in_progress')
                        const AppBadge(
                          label: 'In Progress',
                          tone: AppBadgeTone.primary,
                        ),
                      if (task.isDone)
                        const AppBadge(
                          label: 'Completed',
                          tone: AppBadgeTone.success,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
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
