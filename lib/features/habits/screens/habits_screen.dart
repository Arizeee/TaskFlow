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
import '../providers/habits_providers.dart';
import '../widgets/habit_card.dart';

/// Habits tab: today's progress card + the list of habit cards with
/// streaks and week dots. All data comes from [habitsProvider].
class HabitsScreen extends ConsumerWidget {
  const HabitsScreen({super.key});

  void _openForm(BuildContext context, {String? habitId}) => context.push(
    habitId == null ? AppRoutes.newHabit : AppRoutes.editHabitPath(habitId),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habitsAsync = ref.watch(habitsProvider);
    final habits = ref.watch(visibleHabitsProvider);
    final doneToday = ref.watch(doneTodayCountProvider);

    if (habitsAsync.hasError) {
      return Scaffold(
        body: ApiFailure(
          error: habitsAsync.error,
          retry: () => ref.invalidate(habitsProvider),
        ),
      );
    }
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        key: const Key('habits-fab'),
        heroTag: 'habits-fab',
        tooltip: 'New habit',
        onPressed: () => _openForm(context),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.surface,
        shape: const CircleBorder(),
        child: const Icon(Icons.add_rounded, size: 28),
      ),
      body: SafeArea(
        child: habitsAsync.isLoading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : RefreshIndicator(
                onRefresh: () => apiAction(
                  context,
                  () => ref.read(habitsProvider.notifier).reload(),
                ),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xl,
                    AppSpacing.lg,
                    AppSpacing.xxxl,
                  ),
                  children: [
                    Text('Habits', style: AppTextStyles.headlineLarge),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Small routines, compounded daily.',
                      style: AppTextStyles.caption,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (habits.isEmpty)
                      AppCard(
                        child: EmptyState(
                          icon: Icons.event_repeat_rounded,
                          title: 'No habits yet',
                          message:
                              'Pick one small routine — a run, a chapter, a glass '
                              'of water — and check in every day. Tap the button '
                              'to start your first habit.',
                        ),
                      )
                    else ...[
                      _TodayProgressCard(
                        key: const Key('habits-progress-card'),
                        done: doneToday,
                        total: habits.length,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      for (var i = 0; i < habits.length; i++) ...[
                        if (i > 0) const SizedBox(height: AppSpacing.md),
                        HabitCard(
                          key: Key('habit-card-${habits[i].id}'),
                          habit: habits[i],
                          onToggle: () => apiAction(
                            context,
                            () => ref
                                .read(habitsProvider.notifier)
                                .toggleDay(habits[i].id),
                          ),
                          onOpen: () =>
                              _openForm(context, habitId: habits[i].id),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
      ),
    );
  }
}

/// "Today's progress" banner above the habit list — done count, linear
/// bar and a nudge line that adapts to the state.
class _TodayProgressCard extends StatelessWidget {
  const _TodayProgressCard({
    super.key,
    required this.done,
    required this.total,
  });

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final allDone = done >= total;
    final progress = total == 0 ? 0.0 : done / total;

    // Primary-blue banner card, visually consistent with AppCard
    // (18px radius, hairline-free border, same soft shadow) but with its
    // own background — AppCard itself only renders white surfaces.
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
          Row(
            children: [
              Expanded(
                child: Text(
                  "Today's progress",
                  style: AppTextStyles.titleSmall.copyWith(
                    color: AppColors.surface,
                  ),
                ),
              ),
              Text(
                '$done of $total',
                key: const Key('habits-progress-count'),
                style: AppTextStyles.titleSmall.copyWith(
                  color: AppColors.primaryLight,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              key: const Key('habits-progress-bar'),
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.25),
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.surface,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            allDone
                ? 'All habits checked in — streaks are safe.'
                : total - done == 1
                ? 'One habit to go — keep the chain alive.'
                : '${total - done} habits left today — keep the chains alive.',
            style: AppTextStyles.caption.copyWith(
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }
}
