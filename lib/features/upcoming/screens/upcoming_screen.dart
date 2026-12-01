import '../../../shared/widgets/api_feedback.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../dashboard/widgets/agenda_tile.dart';
import '../../dashboard/widgets/today_task_tile.dart';
import '../../schedule/providers/schedule_providers.dart';
import '../../tasks/providers/tasks_providers.dart';
import '../providers/upcoming_providers.dart';

/// Full-screen planning view: every pending task and scheduled session in
/// the next 14 days, grouped into "Next 7 days" and "Following week".
/// Opened from the dashboard's "Next 7 days" preview card.
class UpcomingScreen extends ConsumerWidget {
  const UpcomingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasksAsync = ref.watch(tasksProvider);
    final scheduleAsync = ref.watch(scheduleEntriesProvider);
    final isLoading = tasksAsync.isLoading || scheduleAsync.isLoading;
    final nextWeek = ref.watch(nextWeekDaysProvider);
    final followingWeek = ref.watch(followingWeekDaysProvider);
    final tasksNotifier = ref.read(tasksProvider.notifier);

    final allDays = ref.watch(upcomingDaysProvider);
    final totalTasks = allDays.fold(0, (sum, d) => sum + d.taskCount);
    final totalSessions = allDays.fold(0, (sum, d) => sum + d.sessionCount);
    final nextUp = allDays.isEmpty ? null : allDays.first;

    if (tasksAsync.hasError || scheduleAsync.hasError) {
      return Scaffold(body: ApiFailure(
        error: tasksAsync.error ?? scheduleAsync.error,
        retry: () {
          ref.invalidate(tasksProvider);
          ref.invalidate(scheduleEntriesProvider);
        },
      ));
    }

    return Scaffold(
      key: const Key('upcoming-screen'),
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Upcoming')),
      body: SafeArea(
        child: isLoading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.xxxl,
                ),
                children: [
                  _WindowSummaryCard(
                    key: const Key('upcoming-summary-card'),
                    tasks: totalTasks,
                    sessions: totalSessions,
                    nextUpLabel: nextUp?.heading(),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  if (allDays.isEmpty)
                    AppCard(
                      child: EmptyState(
                        icon: Icons.event_note_rounded,
                        title: 'Nothing planned yet',
                        message:
                            'No tasks or sessions in the next two weeks. '
                            'Enjoy the calm — or add a task and schedule '
                            'time for it.',
                      ),
                    )
                  else ...[
                    if (nextWeek.isNotEmpty) ...[
                      _sectionLabel(
                        'Next 7 days',
                        const Key('upcoming-section-next'),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      for (var i = 0; i < nextWeek.length; i++) ...[
                        if (i > 0) const SizedBox(height: AppSpacing.md),
                        _UpcomingDayCard(
                          day: nextWeek[i],
                          onToggleTask: (id) => apiAction(
                            context,
                            () => tasksNotifier.toggle(id),
                          ),
                        ),
                      ],
                    ],
                    if (followingWeek.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xl),
                      _sectionLabel(
                        'Following week',
                        const Key('upcoming-section-following'),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      for (var i = 0; i < followingWeek.length; i++) ...[
                        if (i > 0) const SizedBox(height: AppSpacing.md),
                        _UpcomingDayCard(
                          day: followingWeek[i],
                          onToggleTask: (id) => apiAction(
                            context,
                            () => tasksNotifier.toggle(id),
                          ),
                        ),
                      ],
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Items disappear as you complete tasks and as days '
                      'pass. Sessions are managed on the Schedule tab.',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textDisabled,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
      ),
    );
  }

  Widget _sectionLabel(String title, Key key) =>
      Text(title, key: key, style: AppTextStyles.titleLarge);
}

/// Primary-blue banner at the top of the Upcoming screen — totals for the
/// whole 14-day window plus the next item's day label.
class _WindowSummaryCard extends StatelessWidget {
  const _WindowSummaryCard({
    super.key,
    required this.tasks,
    required this.sessions,
    this.nextUpLabel,
  });

  final int tasks;
  final int sessions;
  final String? nextUpLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Next 14 days',
            style: AppTextStyles.titleSmall.copyWith(color: AppColors.surface),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            formatUpcomingCounts(tasks, sessions),
            key: const Key('upcoming-summary-counts'),
            style: AppTextStyles.headlineSmall.copyWith(
              color: AppColors.surface,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Icon(
                Icons.bolt_rounded,
                size: 16,
                color: Colors.white.withValues(alpha: 0.85),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                nextUpLabel == null
                    ? 'Your window is clear.'
                    : 'Next up: $nextUpLabel',
                style: AppTextStyles.caption.copyWith(
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// One day inside a section: header row (weekday label + counts) and the
/// day's items — sessions and tasks merged in chronological order.
class _UpcomingDayCard extends StatelessWidget {
  const _UpcomingDayCard({required this.day, required this.onToggleTask});

  final UpcomingDay day;
  final void Function(String taskId) onToggleTask;

  String get _dateKey =>
      '${day.date.year}-${day.date.month.toString().padLeft(2, '0')}-'
      '${day.date.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return AppCard(
      key: Key('upcoming-day-$_dateKey'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(day.heading(), style: AppTextStyles.titleMedium),
              ),
              Text(
                day.countsLabel(),
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const Divider(height: AppSpacing.lg, color: AppColors.borderLight),
          for (var i = 0; i < day.items.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: AppColors.borderLight),
            _item(day.items[i]),
          ],
        ],
      ),
    );
  }

  Widget _item(UpcomingItem item) {
    if (item.isTask) {
      final task = item.task!;
      return TodayTaskTile(
        key: Key('upcoming-task-${task.id}'),
        task: task,
        onToggle: () => onToggleTask(task.id),
      );
    }
    final entry = item.entry!;
    return AgendaTile(key: Key('upcoming-session-${entry.id}'), entry: entry);
  }
}
