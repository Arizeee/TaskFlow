import '../../../shared/widgets/api_feedback.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../tasks/providers/tasks_providers.dart';
import '../../tasks/widgets/task_tile.dart';
import '../providers/schedule_providers.dart';
import '../widgets/month_calendar.dart';
import '../widgets/schedule_tile.dart';

/// Calendar and agenda backed by the shared API repositories.
class ScheduleScreen extends ConsumerWidget {
  const ScheduleScreen({super.key});

  void _openForm(BuildContext context, {String? entryId}) => context.push(
    entryId == null
        ? AppRoutes.newSchedule
        : AppRoutes.editSchedulePath(entryId),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entriesAsync = ref.watch(scheduleEntriesProvider);
    final selectedDay = ref.watch(selectedDayProvider);
    final dayEntries = ref.watch(selectedDayEntriesProvider);
    // Phase 4 tasks that fall on the selected day — same reactive source
    // the Tasks tab and dashboard use, so a toggle here syncs everywhere.
    final dayTasks = ref.watch(tasksDueOnDayProvider(selectedDay));
    final tasksAsync = ref.watch(tasksProvider);
    final monthEntries = ref.watch(monthEntriesProvider);
    final horizontal = MediaQuery.sizeOf(context).width > 860
        ? (MediaQuery.sizeOf(context).width - 820) / 2
        : AppSpacing.lg;
    final now = DateTime.now();

    if (entriesAsync.hasError) {
      return Scaffold(
        body: ApiFailure(
          error: entriesAsync.error,
          retry: () => ref.invalidate(scheduleEntriesProvider),
        ),
      );
    }
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('schedule-fab'),
        heroTag: 'schedule-fab',
        tooltip: 'New schedule',
        onPressed: () => _openForm(context),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.surface,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah jadwal'),
      ),
      body: SafeArea(
        child: entriesAsync.isLoading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : RefreshIndicator(
                onRefresh: () => apiAction(context, () async {
                  await Future.wait([
                    ref.read(scheduleEntriesProvider.notifier).reload(),
                    ref.read(tasksProvider.notifier).reload(),
                  ]);
                }),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    horizontal,
                    AppSpacing.xl,
                    horizontal,
                    100,
                  ),
                  children: [
                    Text('Schedule', style: AppTextStyles.headlineLarge),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Rencanakan waktumu, jalani hari lebih terarah.',
                      style: AppTextStyles.caption,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppCard(
                      onTap: () => context.push(AppRoutes.aiPlanner),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: AppRadius.input,
                            ),
                            child: const Icon(
                              Icons.auto_awesome_rounded,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'AI Smart Planner',
                                  style: AppTextStyles.titleMedium,
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  'Susun aktivitasmu menjadi rencana harian.',
                                  style: AppTextStyles.caption,
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.primary,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: AppRadius.card,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.calendar_month_rounded,
                            color: AppColors.primary,
                            size: 32,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${monthEntries.length} aktivitas bulan ini',
                                  style: AppTextStyles.titleMedium,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Pilih tanggal untuk melihat rencanamu.',
                                  style: AppTextStyles.caption,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    const MonthCalendar(),
                    const SizedBox(height: AppSpacing.xl),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            formatDayHeading(selectedDay),
                            key: const Key('schedule-day-heading'),
                            style: AppTextStyles.titleLarge,
                          ),
                        ),
                        Text(
                          '${dayEntries.length} '
                          '${dayEntries.length == 1 ? 'activity' : 'activities'}',
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (dayEntries.isEmpty)
                      AppCard(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.xl,
                          ),
                          child: Column(
                            children: [
                              EmptyState(
                                icon: Icons.event_busy_outlined,
                                title: 'No activities',
                                message: 'Beri ruang untuk hal yang ingin kamu lakukan.',
                              ),
                              const SizedBox(height: 12),
                              TextButton.icon(
                                onPressed: () => _openForm(context),
                                icon: const Icon(Icons.add_rounded),
                                label: const Text('Rencanakan aktivitas'),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      AppCard(
                        child: Column(
                          children: [
                            for (var i = 0; i < dayEntries.length; i++) ...[
                              if (i > 0)
                                const Divider(
                                  height: 1,
                                  color: AppColors.borderLight,
                                ),
                              ScheduleTile(
                                key: Key('schedule-tile-${dayEntries[i].id}'),
                                entry: dayEntries[i],
                                now: now,
                                onOpen: () => _openForm(
                                  context,
                                  entryId: dayEntries[i].id,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    const SizedBox(height: AppSpacing.xl),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Tasks due this day',
                            key: const Key('schedule-tasks-heading'),
                            style: AppTextStyles.titleLarge,
                          ),
                        ),
                        Text(
                          '${dayTasks.length} '
                          '${dayTasks.length == 1 ? 'task' : 'tasks'}',
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (tasksAsync.hasError)
                      ApiFailure(
                        error: tasksAsync.error,
                        retry: () => ref.invalidate(tasksProvider),
                      )
                    else if (tasksAsync.isLoading)
                      const Center(child: CircularProgressIndicator())
                    else if (dayTasks.isEmpty)
                      AppCard(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.lg,
                            horizontal: AppSpacing.sm,
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.check_circle_outline_rounded,
                                size: 20,
                                color: AppColors.success,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  'No tasks due on this day.',
                                  style: AppTextStyles.bodyMedium,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      AppCard(
                        child: Column(
                          children: [
                            for (var i = 0; i < dayTasks.length; i++) ...[
                              if (i > 0)
                                const Divider(
                                  height: 1,
                                  color: AppColors.borderLight,
                                ),
                              TaskTile(
                                key: Key(
                                  'schedule-task-tile-${dayTasks[i].id}',
                                ),
                                task: dayTasks[i],
                                now: now,
                                onToggle: () => apiAction(
                                  context,
                                  () => ref
                                      .read(tasksProvider.notifier)
                                      .toggle(dayTasks[i].id),
                                ),
                                onOpen: () => context.push(
                                  AppRoutes.editTaskPath(dayTasks[i].id),
                                ),
                              ),
                            ],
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
