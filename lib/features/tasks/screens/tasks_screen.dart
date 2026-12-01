import '../../../shared/widgets/api_feedback.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/empty_state.dart';
import '../models/task.dart';
import '../providers/tasks_providers.dart';
import '../widgets/task_tile.dart';

/// Tasks tab: filter chips + grouped task list + "new task" FAB.
/// All data comes from the authenticated user's API-backed task provider.
class TasksScreen extends ConsumerWidget {
  const TasksScreen({super.key});

  Future<void> _openForm(
    BuildContext context,
    WidgetRef ref, {
    String? taskId,
  }) async {
    final filter = ref.read(taskFilterProvider);
    var path = taskId == null
        ? AppRoutes.newTask
        : AppRoutes.editTaskPath(taskId);
    if (taskId == null &&
        (filter == TaskFilter.today || filter == TaskFilter.upcoming)) {
      final now = DateTime.now();
      final due = DateTime(
        now.year,
        now.month,
        now.day + (filter == TaskFilter.upcoming ? 1 : 0),
      );
      path = Uri(
        path: path,
        queryParameters: {'deadline': DateFormat('yyyy-MM-dd').format(due)},
      ).toString();
    }
    final saved = await context.push<bool>(path);
    // New tasks start pending, so they cannot appear in the Done filter.
    if (context.mounted &&
        saved == true &&
        taskId == null &&
        filter == TaskFilter.done) {
      ref.read(taskFilterProvider.notifier).state = TaskFilter.all;
    }
  }

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasksAsync = ref.watch(tasksProvider);
    final sections = ref.watch(taskSectionsProvider);
    final tasksNotifier = ref.read(tasksProvider.notifier);
    final now = DateTime.now();

    if (tasksAsync.hasError) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Tasks'),
          leading: BackButton(onPressed: () => _back(context)),
        ),
        body: ApiFailure(
          error: tasksAsync.error,
          retry: () => ref.invalidate(tasksProvider),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasks'),
        leading: BackButton(onPressed: () => _back(context)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('tasks-fab'),
        heroTag: 'tasks-fab',
        tooltip: 'New task',
        onPressed: () => _openForm(context, ref),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.surface,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah task'),
      ),
      body: SafeArea(
        child: tasksAsync.isLoading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : RefreshIndicator(
                onRefresh: () =>
                    apiAction(context, () => tasksNotifier.reload()),
                child: _TaskList(
                  sections: sections,
                  now: now,
                  onToggle: (id) =>
                      apiAction(context, () => tasksNotifier.toggle(id)),
                  onOpen: (id) => _openForm(context, ref, taskId: id),
                ),
              ),
      ),
    );
  }
}

class _TaskList extends ConsumerWidget {
  const _TaskList({
    required this.sections,
    required this.now,
    required this.onToggle,
    required this.onOpen,
  });

  final List<TaskSection> sections;
  final DateTime now;
  final ValueChanged<String> onToggle;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(taskFilterProvider);
    final hasAnyTask = sections.any((s) => s.tasks.isNotEmpty);
    final all = ref.watch(tasksProvider).valueOrNull ?? const <Task>[];
    final done = all.where((t) => t.isDone).length;
    final overdue = all.where((t) => t.isOverdue(now)).length;
    final active = all.where((t) => t.apiStatus == 'in_progress').length;
    final horizontal = MediaQuery.sizeOf(context).width > 860
        ? (MediaQuery.sizeOf(context).width - 820) / 2
        : AppSpacing.lg;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(horizontal, AppSpacing.xl, horizontal, 100),
      children: [
        Text('Daftar task', style: AppTextStyles.headlineLarge),
        const SizedBox(height: AppSpacing.xs),
        Builder(
          builder: (context) {
            final all = sections.expand((s) => s.tasks);
            final pending = all.where((t) => !t.isDone).length;
            final done = all.where((t) => t.isDone).length;
            return Text(
              '$pending belum selesai · $done selesai pada filter ini',
              style: AppTextStyles.caption,
            );
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: AppColors.primarySoft,
            borderRadius: AppRadius.card,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.checklist_rounded,
                    size: 30,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Sedikit progres, setiap hari.',
                      style: AppTextStyles.titleMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                '$done dari ${all.length} task selesai',
                style: AppTextStyles.bodyMedium,
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: AppRadius.pill,
                child: LinearProgressIndicator(
                  value: all.isEmpty ? 0 : done / all.length,
                  minHeight: 7,
                  backgroundColor: AppColors.surface,
                  color: AppColors.primary,
                  semanticsLabel: 'Progres seluruh task',
                  semanticsValue: '$done dari ${all.length} selesai',
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  Text(
                    '${all.length - done} belum selesai',
                    style: AppTextStyles.caption,
                  ),
                  Text(
                    '$active sedang dikerjakan',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                  if (overdue > 0)
                    Text(
                      '$overdue lewat deadline',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.danger,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        // Filter chips
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: TaskFilter.values.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
            itemBuilder: (context, index) {
              final value = TaskFilter.values[index];
              final selected = filter == value;
              return ChoiceChip(
                key: Key('filter-${value.name}'),
                label: Text(value.label),
                selected: selected,
                onSelected: (_) =>
                    ref.read(taskFilterProvider.notifier).state = value,
                showCheckmark: false,
                labelStyle: AppTextStyles.labelLarge.copyWith(
                  color: selected ? AppColors.surface : AppColors.textSecondary,
                ),
                selectedColor: AppColors.primary,
                backgroundColor: AppColors.surface,
                side: BorderSide(
                  color: selected ? AppColors.primary : AppColors.border,
                ),
                shape: RoundedRectangleBorder(borderRadius: AppRadius.pill),
                visualDensity: VisualDensity.compact,
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Text(switch (filter) {
          TaskFilter.all =>
            'Semua task, dikelompokkan berdasarkan deadline dan status.',
          TaskFilter.today =>
            'Task dengan deadline hari ini, termasuk yang sudah selesai.',
          TaskFilter.upcoming =>
            'Task yang belum selesai dengan deadline setelah hari ini.',
          TaskFilter.done => 'Semua task yang sudah selesai.',
        }, style: AppTextStyles.caption),
        const SizedBox(height: AppSpacing.lg),
        if (!hasAnyTask)
          AppCard(
            child: EmptyState(
              icon: Icons.fact_check_outlined,
              title: 'Belum ada task',
              message: switch (filter) {
                TaskFilter.today => 'Belum ada task dengan deadline hari ini. Tekan + untuk menambahkannya.',
                TaskFilter.upcoming => 'Belum ada task mendatang. Tekan + untuk merencanakan task berikutnya.',
                TaskFilter.done =>
                  'Task akan muncul di sini setelah ditandai selesai.',
                _ => 'Buat task pertama menggunakan tombol +.',
              },
            ),
          ),
        for (final section in sections)
          if (section.tasks.isNotEmpty) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    section.title,
                    key: Key('section-${section.title}'),
                    style: AppTextStyles.titleLarge.copyWith(
                      color: section.danger ? AppColors.danger : null,
                    ),
                  ),
                ),
                Text('${section.tasks.length}', style: AppTextStyles.caption),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            AppCard(
              child: Column(
                children: [
                  for (var i = 0; i < section.tasks.length; i++) ...[
                    if (i > 0)
                      const Divider(height: 1, color: AppColors.borderLight),
                    TaskTile(
                      key: Key('task-tile-${section.tasks[i].id}'),
                      task: section.tasks[i],
                      now: now,
                      onToggle: () => onToggle(section.tasks[i].id),
                      onOpen: () => onOpen(section.tasks[i].id),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
          ],
      ],
    );
  }
}
