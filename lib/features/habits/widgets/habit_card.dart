import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/app_card.dart';
import '../models/habit.dart';

/// One habit on the tab list: accent icon bubble, name + streak footer,
/// the current week's check-in dots and a big tap target that toggles
/// today's check-in. Tapping the card itself opens the edit form.
class HabitCard extends StatelessWidget {
  const HabitCard({
    super.key,
    required this.habit,
    required this.onToggle,
    this.onOpen,
  });

  final Habit habit;
  final VoidCallback onToggle;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now().toUtc();
    final doneToday = habit.isDoneOn(now);
    final streak = habit.currentStreak(now);

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: habit.accent.soft,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    habit.icon.data,
                    size: 22,
                    color: habit.accent.color,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        habit.name,
                        style: AppTextStyles.titleSmall.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(
                            Icons.local_fire_department_rounded,
                            size: 14,
                            color: streak > 0
                                ? const Color(0xFFF97316)
                                : AppColors.textDisabled,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            streak > 0
                                ? '$streak ${habit.frequency == 'weekly' ? 'minggu' : 'hari'} beruntun'
                                : 'Mulai hari ini',
                            style: AppTextStyles.caption.copyWith(
                              color: streak > 0
                                  ? AppColors.textSecondary
                                  : AppColors.textDisabled,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                _CheckButton(
                  key: Key('habit-check-${habit.id}'),
                  done: doneToday,
                  accent: habit.accent,
                  onTap: () {
                    if (habit.todayStatus == 'not_checked_in') onToggle();
                  },
                ),
              ],
            ),
            if (habit.description.trim().isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                habit.description,
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textSecondary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            WeekDots(
              pattern: habit.weekPattern(now),
              accentColor: habit.accent.color,
              todayIndex: now.weekday - 1,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '${habit.weekDoneCount(now)} of ${habit.targetDaysPerWeek} days this week',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.textDisabled,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Round check-in toggle. Completed: filled green circle with a check;
/// open: hairline circle that invites a tap.
class _CheckButton extends StatelessWidget {
  const _CheckButton({
    super.key,
    required this.done,
    required this.accent,
    required this.onTap,
  });

  final bool done;
  final HabitAccent accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: done ? AppColors.success : Colors.transparent,
          border: done ? null : Border.all(color: AppColors.border, width: 2),
        ),
        child: done
            ? const Icon(
                Icons.check_rounded,
                size: 22,
                color: AppColors.surface,
              )
            : null,
      ),
    );
  }
}

/// Monday-first week row of 7 lettered dots for [HabitCard].
class WeekDots extends StatelessWidget {
  const WeekDots({
    super.key,
    required this.pattern,
    required this.accentColor,
    required this.todayIndex,
  });

  /// Completion flags, Monday-first (exactly 7 entries).
  final List<bool> pattern;
  final Color accentColor;

  /// Index (0–6) of today inside the week; drawn with a highlight ring.
  final int todayIndex;

  static const List<String> _letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < 7; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.sm),
          Expanded(child: _dot(i)),
        ],
      ],
    );
  }

  Widget _dot(int i) {
    final done = pattern[i];
    final isToday = i == todayIndex;
    final future = i > todayIndex;

    final background = done
        ? accentColor
        : future
        ? AppColors.borderLight
        : AppColors.background;
    final foreground = done
        ? AppColors.surface
        : future
        ? AppColors.textDisabled
        : AppColors.textSecondary;

    return Container(
      height: 28,
      decoration: BoxDecoration(
        color: background,
        shape: BoxShape.circle,
        border: isToday
            ? Border.all(color: accentColor, width: 2)
            : Border.all(color: AppColors.border, width: done ? 0 : 1),
      ),
      alignment: Alignment.center,
      child: Text(
        _letters[i],
        style: AppTextStyles.caption.copyWith(
          color: foreground,
          fontSize: 11,
          fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
    );
  }
}
