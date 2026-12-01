import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/repositories/category_catalog.dart';
import '../../../shared/widgets/app_badge.dart';
import '../models/schedule_entry.dart';
import '../providers/schedule_providers.dart';

/// A schedule block inside the day agenda list:
/// time range | category-colored rail | title + location (+ reminder chip).
/// Tap opens the edit form (wired by the parent screen).
class ScheduleTile extends StatelessWidget {
  const ScheduleTile({
    super.key,
    required this.entry,
    required this.now,
    this.onOpen,
  });

  final ScheduleEntry entry;
  final DateTime now;
  final VoidCallback? onOpen;

  /// Past block (already ended)? Rendered dimmed with a "Done" tint.
  DateTime get _start => DateTime(
    entry.day.year,
    entry.day.month,
    entry.day.day,
  ).add(Duration(minutes: _minutes(entry.startTime)));
  DateTime get _end =>
      entry.endsAt ??
      DateTime(
        entry.day.year,
        entry.day.month,
        entry.day.day,
      ).add(Duration(minutes: _minutes(entry.endTime)));
  bool get _isPast => !_end.isAfter(now);

  /// Ongoing block (started but not finished)? Highlighted.
  bool get _isOngoing {
    return !_isPast && !_start.isAfter(now);
  }

  static int _minutes(String hhmm) {
    final parts = hhmm.split(':');
    final h = int.tryParse(parts.isNotEmpty ? parts[0] : '') ?? 0;
    final m = int.tryParse(parts.length > 1 ? parts[1] : '') ?? 0;
    return h * 60 + m;
  }

  @override
  Widget build(BuildContext context) {
    final category = CategoryCatalog.byId(entry.categoryId);
    final titleStyle = _isPast
        ? AppTextStyles.titleMedium.copyWith(color: AppColors.textDisabled)
        : AppTextStyles.titleMedium;
    final timeColor = _isPast
        ? AppColors.textDisabled
        : _isOngoing
        ? AppColors.primary
        : AppColors.textPrimary;
    final railColor = _isPast ? AppColors.border : category.color;

    return InkWell(
      key: onOpen != null ? const Key('schedule-tile-open') : null,
      onTap: onOpen,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 68,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    formatScheduleTime(entry.startTime),
                    style: AppTextStyles.titleSmall.copyWith(color: timeColor),
                  ),
                  Text(
                    formatScheduleTime(entry.endTime),
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Container(
              width: 4,
              height: 44,
              decoration: BoxDecoration(
                color: railColor,
                borderRadius: BorderRadius.circular(AppRadius.full),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.title,
                    style: titleStyle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Text(
                      category.name,
                      style: AppTextStyles.caption.copyWith(
                        color: category.color,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (_start.year != _end.year ||
                      _start.month != _end.month ||
                      _start.day != _end.day)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Text(
                        '${_start.day}/${_start.month}/${_start.year} – ${_end.day}/${_end.month}/${_end.year}',
                        style: AppTextStyles.caption,
                      ),
                    ),
                  Row(
                    children: [
                      if (entry.hasLocation) ...[
                        Icon(
                          Icons.notes_rounded,
                          size: 13,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Flexible(
                          child: Text(
                            entry.location,
                            style: AppTextStyles.caption,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                      ],
                      if (_isOngoing)
                        const AppBadge(
                          label: 'Ongoing',
                          tone: AppBadgeTone.primary,
                        )
                      else if (entry.reminder != ScheduleReminder.none) ...[
                        Icon(
                          Icons.notifications_active_outlined,
                          size: 13,
                          color: AppColors.warning,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          '${entry.reminder.label} before',
                          style: AppTextStyles.caption,
                        ),
                      ],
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
