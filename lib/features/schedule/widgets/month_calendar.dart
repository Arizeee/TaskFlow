import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/repositories/category_catalog.dart';
import '../../../shared/widgets/app_card.dart';
import '../models/schedule_entry.dart';
import '../providers/schedule_providers.dart';

/// Interactive month calendar (Monday-first, 6-row grid):
/// month header with prev/next arrows, weekday labels, day cells with
/// selected/today states and up to three category-colored event dots.
class MonthCalendar extends ConsumerWidget {
  const MonthCalendar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(visibleMonthProvider);
    final selectedDay = ref.watch(selectedDayProvider);
    final byDay = ref.watch(monthEntryCountByDayProvider);
    final days = gridDaysOfMonth(month);

    return AppCard(
      child: Column(
        children: [
          _Header(month: month),
          const SizedBox(height: AppSpacing.sm),
          _WeekdayRow(),
          const SizedBox(height: AppSpacing.xs),
          for (var week = 0; week < days.length; week++)
            _WeekRow(
              days: days[week],
              month: month,
              selectedDay: selectedDay,
              byDay: byDay,
            ),
          const SizedBox(height: AppSpacing.md),
          const Divider(color: AppColors.borderLight),
          Wrap(
            spacing: 14,
            runSpacing: 8,
            children: [
              for (final category in CategoryCatalog.all.where(
                (category) => byDay.values
                    .expand((entries) => entries)
                    .any((e) => e.categoryId == category.id),
              ))
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(radius: 4, backgroundColor: category.color),
                    const SizedBox(width: 6),
                    Text(category.name, style: AppTextStyles.caption),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// Six Monday-first weeks covering [month] (42 cells). Public so tests
  /// can verify the grid math.
  static List<List<DateTime>> gridDaysOfMonth(DateTime month) {
    final first = DateTime(month.year, month.month, 1);
    final gridStart = first.subtract(Duration(days: first.weekday - 1));
    return [
      for (var w = 0; w < 6; w++)
        [
          for (var d = 0; d < 7; d++)
            DateTime(
              gridStart.year,
              gridStart.month,
              gridStart.day + w * 7 + d,
            ),
        ],
    ];
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.month});

  final DateTime month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        Expanded(
          child: Text(
            formatMonthLabel(month),
            key: const Key('calendar-month-label'),
            style: AppTextStyles.titleLarge,
          ),
        ),
        IconButton(
          tooltip: 'Hari ini',
          onPressed: () {
            final today = ScheduleEntry.dayOf(DateTime.now());
            ref.read(selectedDayProvider.notifier).state = today;
            ref.read(visibleMonthProvider.notifier).state = DateTime(
              today.year,
              today.month,
            );
          },
          icon: const Icon(Icons.today_rounded),
          color: AppColors.primary,
        ),
        IconButton(
          key: const Key('calendar-prev-month'),
          onPressed: () => _shift(ref, -1),
          icon: const Icon(Icons.chevron_left_rounded),
          color: AppColors.textSecondary,
          tooltip: 'Previous month',
        ),
        IconButton(
          key: const Key('calendar-next-month'),
          onPressed: () => _shift(ref, 1),
          icon: const Icon(Icons.chevron_right_rounded),
          color: AppColors.textSecondary,
          tooltip: 'Next month',
        ),
      ],
    );
  }

  void _shift(WidgetRef ref, int months) {
    final m = ref.read(visibleMonthProvider);
    ref.read(visibleMonthProvider.notifier).state = DateTime(
      m.year,
      m.month + months,
    );
  }
}

class _WeekdayRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    const labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return Row(
      children: [
        for (final label in labels)
          Expanded(
            child: Center(child: Text(label, style: AppTextStyles.caption)),
          ),
      ],
    );
  }
}

class _WeekRow extends ConsumerWidget {
  const _WeekRow({
    required this.days,
    required this.month,
    required this.selectedDay,
    required this.byDay,
  });

  final List<DateTime> days;
  final DateTime month;
  final DateTime selectedDay;
  final Map<DateTime, List<ScheduleEntry>> byDay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        for (final day in days)
          Expanded(
            child: _DayCell(
              day: day,
              inMonth: day.month == month.month,
              isSelected: _sameDay(day, selectedDay),
              isToday: _sameDay(day, ScheduleEntry.dayOf(DateTime.now())),
              dots: _dotsFor(day),
              onTap: () {
                // Tapping an adjacent-month day also flips the page.
                if (day.month != month.month) {
                  ref.read(visibleMonthProvider.notifier).state = DateTime(
                    day.year,
                    day.month,
                  );
                }
                ref.read(selectedDayProvider.notifier).state = day;
              },
            ),
          ),
      ],
    );
  }

  bool _sameDay(DateTime a, DateTime b) {
    final x = ScheduleEntry.dayOf(a);
    final y = ScheduleEntry.dayOf(b);
    return x.year == y.year && x.month == y.month && x.day == y.day;
  }

  List<Color> _dotsFor(DateTime day) {
    final entries = byDay[ScheduleEntry.dayOf(day)];
    if (entries == null) return const [];
    return entries
        .take(3)
        .map((e) => CategoryCatalog.byId(e.categoryId).color)
        .toList();
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.inMonth,
    required this.isSelected,
    required this.isToday,
    required this.dots,
    required this.onTap,
  });

  final DateTime day;
  final bool inMonth;
  final bool isSelected;
  final bool isToday;
  final List<Color> dots;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textColor = isSelected
        ? AppColors.surface
        : !inMonth
        ? AppColors.textDisabled
        : AppColors.textPrimary;

    final boxDecoration = isSelected
        ? BoxDecoration(color: AppColors.primary, shape: BoxShape.circle)
        : BoxDecoration(
            shape: BoxShape.circle,
            border: isToday && inMonth
                ? Border.all(color: AppColors.primary, width: 1.4)
                : null,
          );

    return Semantics(
      button: true,
      selected: isSelected,
      label:
          '${formatDayHeading(day)}, ${day.year}${isToday ? ', hari ini' : ''}',
      child: InkWell(
        key: Key('day-${day.year}-${day.month}-${day.day}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 160),
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: boxDecoration,
                child: Text(
                  '${day.day}',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: textColor,
                    fontWeight: isSelected || isToday ? FontWeight.w700 : null,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              SizedBox(
                height: 6,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (final color in dots)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 1),
                        child: Container(
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
