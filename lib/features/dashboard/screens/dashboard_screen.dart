import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/api_feedback.dart';
import '../../../shared/widgets/app_section_header.dart';
import '../../habits/providers/habits_providers.dart';
import '../../schedule/providers/schedule_providers.dart';
import '../../tasks/providers/tasks_providers.dart';
import '../../upcoming/providers/upcoming_providers.dart';
import '../providers/dashboard_providers.dart';
import '../widgets/agenda_tile.dart';
import '../widgets/greeting_header.dart';
import '../widgets/stat_card.dart';
import '../widgets/today_task_tile.dart';

/// Home tab: greeting, today's stats, to-do list and agenda preview.
/// Original dashboard layout backed by the live task, schedule and habit APIs.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final taskState = ref.watch(tasksProvider);
    final scheduleState = ref.watch(scheduleEntriesProvider);
    final habitState = ref.watch(habitsProvider);

    void retry() {
      ref.invalidate(tasksProvider);
      ref.invalidate(scheduleEntriesProvider);
      ref.invalidate(habitsProvider);
    }

    final error = taskState.error ?? scheduleState.error ?? habitState.error;
    if (error != null) {
      return Scaffold(
        body: SafeArea(
          child: ApiFailure(error: error, retry: retry),
        ),
      );
    }
    if (!taskState.hasValue ||
        !scheduleState.hasValue ||
        !habitState.hasValue) {
      return const Scaffold(
        body: SafeArea(child: Center(child: CircularProgressIndicator())),
      );
    }
    final tasks = ref.watch(todayTasksProvider);
    final agenda = ref.watch(todayAgendaProvider);
    final todoCount = ref.watch(todayTodoCountProvider);
    final doneCount = ref.watch(todayDoneCountProvider);
    final streak = ref.watch(topStreakProvider);
    final upcomingTasks = ref.watch(nextWeekTaskCountProvider);
    final upcomingSessions = ref.watch(nextWeekSessionCountProvider);
    final tasksNotifier = ref.read(tasksProvider.notifier);

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => apiAction(context, () async {
            await Future.wait([
              ref.read(tasksProvider.notifier).reload(),
              ref.read(scheduleEntriesProvider.notifier).reload(),
              ref.read(habitsProvider.notifier).reload(),
            ]);
          }),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xl,
              AppSpacing.lg,
              AppSpacing.xxxl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const GreetingHeader(),
                const SizedBox(height: AppSpacing.xxl),
                Row(
                  children: [
                    Expanded(
                      child: StatCard(
                        icon: Icons.event_available_rounded,
                        iconColor: AppColors.primary,
                        iconBackground: AppColors.primarySoft,
                        value: '$todoCount',
                        label: 'To-do today',
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: StatCard(
                        icon: Icons.check_circle_rounded,
                        iconColor: AppColors.success,
                        iconBackground: AppColors.successSoft,
                        value: '$doneCount',
                        label: 'Done today',
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: StatCard(
                        icon: Icons.local_fire_department_rounded,
                        iconColor: AppColors.warning,
                        iconBackground: AppColors.warningSoft,
                        value: '$streak',
                        label: 'Day streak',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxl),
                _UpcomingPreviewCard(
                  key: const Key('dashboard-upcoming-card'),
                  counts: formatUpcomingCounts(upcomingTasks, upcomingSessions),
                  onTap: () => context.push(AppRoutes.upcoming),
                ),
                const SizedBox(height: AppSpacing.xxl),
                const AppSectionHeader(title: "Today's Tasks"),
                const SizedBox(height: AppSpacing.md),
                if (tasks.isEmpty)
                  AppCard(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.lg,
                      ),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.wb_sunny_outlined,
                            size: 28,
                            color: AppColors.warning,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            'Nothing due today',
                            style: AppTextStyles.titleSmall,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Add tasks from the Tasks tab to see them here.',
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  AppCard(
                    child: Column(
                      children: [
                        for (var i = 0; i < tasks.length; i++) ...[
                          if (i > 0)
                            const Divider(
                              height: 1,
                              color: AppColors.borderLight,
                            ),
                          TodayTaskTile(
                            task: tasks[i],
                            onToggle: () => apiAction(
                              context,
                              () => tasksNotifier.toggle(tasks[i].id),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                const SizedBox(height: AppSpacing.xxl),
                const AppSectionHeader(title: "Today's Agenda"),
                const SizedBox(height: AppSpacing.md),
                AppCard(
                  child: agenda.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.lg,
                          ),
                          child: Text(
                            'Nothing scheduled today',
                            style: AppTextStyles.caption,
                          ),
                        )
                      : Column(
                          children: [
                            for (var i = 0; i < agenda.length; i++) ...[
                              if (i > 0)
                                const Divider(
                                  height: 1,
                                  color: AppColors.borderLight,
                                ),
                              InkWell(
                                onTap: () => context.push(
                                  AppRoutes.editSchedulePath(agenda[i].id),
                                ),
                                child: AgendaTile(entry: agenda[i]),
                              ),
                            ],
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Tappable summary of the week ahead — opens the full-screen Upcoming
/// planning view. Counts update live as tasks are completed.
class _UpcomingPreviewCard extends StatelessWidget {
  const _UpcomingPreviewCard({
    super.key,
    required this.counts,
    required this.onTap,
  });

  /// "2 tasks · 4 sessions" line from the upcoming providers.
  final String counts;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              color: AppColors.primarySoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.calendar_month_rounded,
              size: 22,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Next 7 days', style: AppTextStyles.titleSmall),
                const SizedBox(height: 2),
                Text(
                  counts,
                  key: const Key('dashboard-upcoming-counts'),
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            size: 22,
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }
}
