import '../../../core/network/api_client.dart';
import '../../../core/network/data_revision.dart';
import '../../auth/providers/auth_provider.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../data/repositories/api_repositories.dart';
import '../../../data/repositories/task_repository.dart';
import '../models/task.dart';

/// Single source of task data. Swap the mock implementation here and every
/// screen (tasks tab, dashboard, stats) follows automatically.
final taskRepositoryProvider = Provider<TaskRepository>(
  (ref) => ApiTaskRepository(ref.watch(apiClientProvider)),
);

/// All tasks, loaded from the repository. Every CRUD method delegates to
/// the repository first, then mirrors the result into local state.
class TasksNotifier extends AsyncNotifier<List<Task>> {
  final _busy = <String>{};
  @override
  Future<List<Task>> build() {
    final user = ref.watch(authProvider);
    if (user == null) return Future.value([]);
    return ref.watch(taskRepositoryProvider).fetchTasks();
  }

  List<Task> get _current => state.valueOrNull ?? const <Task>[];
  Future<void> reload() async {
    final userId = ref.read(authProvider)?.id;
    final items = await ref.read(taskRepositoryProvider).fetchTasks();
    if (userId != ref.read(authProvider)?.id) return;
    state = AsyncData(items);
    ref.read(dataRevisionProvider.notifier).state++;
  }

  Future<Task> add(Task draft) async {
    final created = await ref.read(taskRepositoryProvider).addTask(draft);
    await reload();
    return created;
  }

  Future<void> save(Task item) async {
    await ref.read(taskRepositoryProvider).updateTask(item);
    await reload();
  }

  Future<Task> remove(String id) async {
    final item = _current.firstWhere((e) => e.id == id);
    await ref.read(taskRepositoryProvider).deleteTask(id);
    await reload();
    return item;
  }

  Future<void> restore(Task item) async =>
      throw const ApiException('Penghapusan tidak dapat dibatalkan.');
  Future<void> toggle(String id) async {
    if (!_busy.add(id)) return;
    try {
      final item = _current.firstWhere((e) => e.id == id);
      await ref
          .read(apiClientProvider)
          .request(
            'PATCH',
            '/tasks/$id/status',
            data: {'status': item.isDone ? 'pending' : 'completed'},
          );
      await reload();
    } finally {
      _busy.remove(id);
    }
  }
}

final tasksProvider = AsyncNotifierProvider<TasksNotifier, List<Task>>(
  TasksNotifier.new,
);

// ── Derived selectors ────────────────────────────────────────────────────────

DateTime _today() => Task.dayOf(DateTime.now());

/// Tasks due today, pending first — powers the dashboard and the Today filter.
final todayTasksProvider = Provider<List<Task>>((ref) {
  final tasks = ref.watch(tasksProvider).valueOrNull ?? const <Task>[];
  final today = _today();
  final dueToday = tasks.where((t) => t.isDueOn(today)).toList()
    ..sort(Task.sortCompare);
  return dueToday;
});

final todayTodoCountProvider = Provider<int>(
  (ref) => ref.watch(todayTasksProvider).where((t) => !t.isDone).length,
);

final todayDoneCountProvider = Provider<int>(
  (ref) => ref.watch(todayTasksProvider).where((t) => t.isDone).length,
);

/// Tasks due on [day] regardless of completion, pending first — powers the
/// Schedule tab's "Tasks due this day" section. The family argument keeps
/// the selector reactive: toggling a task anywhere (Tasks tab, dashboard,
/// schedule agenda) re-evaluates every visible day at once.
final tasksDueOnDayProvider = Provider.family<List<Task>, DateTime>((ref, day) {
  final tasks = ref.watch(tasksProvider).valueOrNull ?? const <Task>[];
  final target = Task.dayOf(day);
  final due = tasks.where((t) => t.isDueOn(target)).toList()
    ..sort(Task.sortCompare);
  return due;
});

/// Active filter on the Tasks tab.
final taskFilterProvider = StateProvider<TaskFilter>((ref) => TaskFilter.all);

/// Flat task list for the active filter (Today / Upcoming / Done views).
final filteredTasksProvider = Provider<List<Task>>((ref) {
  final tasks = ref.watch(tasksProvider).valueOrNull ?? const <Task>[];
  final filter = ref.watch(taskFilterProvider);
  final today = _today();

  final Iterable<Task> result = switch (filter) {
    TaskFilter.all => tasks,
    TaskFilter.today => tasks.where((t) => t.isDueOn(today)),
    TaskFilter.upcoming => tasks.where(
      (t) => !t.isDone && t.hasDeadline && Task.dayOf(t.dueDate).isAfter(today),
    ),
    TaskFilter.done => tasks.where((t) => t.isDone),
  };

  final list = result.toList();
  if (filter == TaskFilter.done) {
    list.sort(
      (a, b) =>
          (b.completedAt ?? b.dueDate).compareTo(a.completedAt ?? a.dueDate),
    );
  } else {
    list.sort(Task.sortCompare);
  }
  return list;
});

/// A titled group of tasks rendered as one card on the Tasks tab.
class TaskSection {
  const TaskSection({
    required this.title,
    required this.tasks,
    this.danger = false,
  });

  final String title;
  final List<Task> tasks;

  /// Red section header (used for Overdue).
  final bool danger;
}

/// Grouped sections for the Tasks tab: Overdue / Today / Upcoming / Done
/// on the All filter, or a single section for the other filters.
final taskSectionsProvider = Provider<List<TaskSection>>((ref) {
  final filter = ref.watch(taskFilterProvider);

  if (filter != TaskFilter.all) {
    return [
      TaskSection(
        title: switch (filter) {
          TaskFilter.today => 'Today',
          TaskFilter.upcoming => 'Upcoming',
          _ => 'Completed',
        },
        tasks: ref.watch(filteredTasksProvider),
      ),
    ];
  }

  final tasks = ref.watch(tasksProvider).valueOrNull ?? const <Task>[];
  final today = _today();

  final overdue = tasks.where((t) => t.isOverdue(DateTime.now())).toList()
    ..sort(Task.sortCompare);
  // Sections stay disjoint: a completed task lives only in "Completed".
  final dueToday = tasks.where((t) => t.isDueOn(today) && !t.isDone).toList()
    ..sort(Task.sortCompare);
  final upcoming =
      tasks
          .where(
            (t) =>
                !t.isDone &&
                t.hasDeadline &&
                Task.dayOf(t.dueDate).isAfter(today),
          )
          .toList()
        ..sort(Task.sortCompare);
  final completed = tasks.where((t) => t.isDone).toList()
    ..sort(
      (a, b) =>
          (b.completedAt ?? b.dueDate).compareTo(a.completedAt ?? a.dueDate),
    );

  return [
    if (tasks.any((t) => !t.isDone && !t.hasDeadline))
      TaskSection(
        title: 'Tanpa deadline',
        tasks: tasks.where((t) => !t.isDone && !t.hasDeadline).toList(),
      ),
    if (overdue.isNotEmpty)
      TaskSection(title: 'Overdue', tasks: overdue, danger: true),
    if (dueToday.isNotEmpty) TaskSection(title: 'Today', tasks: dueToday),
    if (upcoming.isNotEmpty) TaskSection(title: 'Upcoming', tasks: upcoming),
    if (completed.isNotEmpty) TaskSection(title: 'Completed', tasks: completed),
  ];
});

// ── Date/time formatting helpers shared by tiles, sections and forms ────────

/// Human due-date label: "Today", "Tomorrow", "Yesterday" or "Nov 12".
String formatDueDate(DateTime date, {DateTime? now}) {
  final reference = Task.dayOf(now ?? DateTime.now());
  final target = Task.dayOf(date);
  final diff = target.difference(reference).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Tomorrow';
  if (diff == -1) return 'Yesterday';
  return DateFormat('MMM d').format(target);
}

/// `14:00` (24h) → `2:00 PM` display label — no BuildContext required.
String formatDueTime(String hhmm) {
  final parts = hhmm.split(':');
  final hour = int.tryParse(parts.isNotEmpty ? parts[0] : '');
  final minute = int.tryParse(parts.length > 1 ? parts[1] : '');
  if (hour == null || minute == null || hour > 23 || minute > 59) return hhmm;
  final period = hour >= 12 ? 'PM' : 'AM';
  var h12 = hour % 12;
  if (h12 == 0) h12 = 12;
  return '$h12:${minute.toString().padLeft(2, '0')} $period';
}

/// `TimeOfDay` → `HH:mm` storage format.
String dueTimeFromTimeOfDay(TimeOfDay time) =>
    '${time.hour.toString().padLeft(2, '0')}:'
    '${time.minute.toString().padLeft(2, '0')}';

/// `HH:mm` storage format → `TimeOfDay` (null when unparsable).
TimeOfDay? timeOfDayFromDueTime(String? hhmm) {
  if (hhmm == null) return null;
  final parts = hhmm.split(':');
  final hour = int.tryParse(parts.isNotEmpty ? parts[0] : '');
  final minute = int.tryParse(parts.length > 1 ? parts[1] : '');
  if (hour == null || minute == null || hour > 23 || minute > 59) return null;
  return TimeOfDay(hour: hour, minute: minute);
}
