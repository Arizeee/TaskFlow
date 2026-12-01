import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../tasks/models/task.dart';
import '../../tasks/providers/tasks_providers.dart';
import '../../schedule/models/schedule_entry.dart';
import '../../schedule/providers/schedule_providers.dart';

/// How far ahead the planning view looks (days, today excluded).
const int upcomingWindowDays = 14;

/// Where the "Next 7 days" section ends and "Following week" begins.
const int upcomingWeekSplit = 7;

/// One merged item inside a day bucket — either a pending task due that
/// day or a scheduled block on it. [timeKey] (`HH:mm`, late items `99:99`)
/// drives the chronological order inside the section card.
class UpcomingItem {
  UpcomingItem.task(Task this.task)
    : entry = null,
      timeKey = task.hasTime ? task.dueTime! : '99:99';

  UpcomingItem.entry(ScheduleEntry this.entry)
    : task = null,
      timeKey = entry.startTime;

  final Task? task;
  final ScheduleEntry? entry;
  final String timeKey;

  bool get isTask => task != null;
}

/// All plan items falling on one day (never empty — empty days are
/// dropped by the planner).
class UpcomingDay {
  const UpcomingDay({required this.date, required this.items});

  /// Midnight-normalized day.
  final DateTime date;
  final List<UpcomingItem> items;

  int get taskCount => items.where((i) => i.isTask).length;
  int get sessionCount => items.length - taskCount;

  /// "Tomorrow", "Wednesday, Nov 25" — label used by day headers.
  String heading({DateTime? now}) {
    final reference = Task.dayOf(now ?? DateTime.now());
    final diff = Task.dayOf(date).difference(reference).inDays;
    if (diff == 1) return 'Tomorrow';
    return DateFormat('EEEE, MMM d').format(date);
  }

  /// "1 task · 2 sessions" (correctly pluralized) for the day header.
  String countsLabel() {
    final parts = <String>[
      taskCount == 1 ? '1 task' : '$taskCount tasks',
      sessionCount == 1 ? '1 session' : '$sessionCount sessions',
    ];
    return parts.join(' · ');
  }
}

/// Pure grouping logic — no Riverpod, so unit tests can feed synthetic
/// task/entry lists with absolute dates.
class UpcomingPlanner {
  /// Buckets for the [windowDays] days after [now] (today excluded),
  /// ordered chronologically; days without any item are dropped.
  /// Tasks must be pending — completed work is no longer "upcoming".
  static List<UpcomingDay> bucketDays({
    required List<Task> tasks,
    required List<ScheduleEntry> entries,
    required DateTime now,
    int windowDays = upcomingWindowDays,
  }) {
    final today = Task.dayOf(now);
    final buckets = <DateTime, List<UpcomingItem>>{};

    for (final task in tasks) {
      if (task.isDone || !task.hasDeadline) continue;
      final diff = Task.dayOf(task.dueDate).difference(today).inDays;
      if (diff < 1 || diff > windowDays) continue;
      buckets
          .putIfAbsent(Task.dayOf(task.dueDate), () => [])
          .add(UpcomingItem.task(task));
    }

    for (final entry in entries) {
      final diff = ScheduleEntry.dayOf(entry.day).difference(today).inDays;
      if (diff < 1 || diff > windowDays) continue;
      buckets
          .putIfAbsent(ScheduleEntry.dayOf(entry.day), () => [])
          .add(UpcomingItem.entry(entry));
    }

    final days = buckets.keys.toList()..sort();
    return [
      for (final day in days)
        UpcomingDay(
          date: day,
          items: buckets[day]!..sort((a, b) => a.timeKey.compareTo(b.timeKey)),
        ),
    ];
  }

  /// Chronological days with offset [from]..[upTo] (inclusive) from the buckets.
  static List<UpcomingDay> within(
    List<UpcomingDay> days,
    DateTime now, {
    required int upTo,
    int from = 1,
  }) {
    final today = Task.dayOf(now);
    return days.where((d) {
      final diff = Task.dayOf(d.date).difference(today).inDays;
      return diff >= from && diff <= upTo;
    }).toList();
  }
}

// ── Providers ───────────────────────────────────────────────────────────────

/// All non-empty day buckets in the 14-day planning window.
final upcomingDaysProvider = Provider<List<UpcomingDay>>((ref) {
  final tasks = ref.watch(tasksProvider).valueOrNull ?? const <Task>[];
  final entries =
      ref.watch(scheduleEntriesProvider).valueOrNull ?? const <ScheduleEntry>[];
  return UpcomingPlanner.bucketDays(
    tasks: tasks,
    entries: entries,
    now: DateTime.now(),
  );
});

/// "Next 7 days" section.
final nextWeekDaysProvider = Provider<List<UpcomingDay>>(
  (ref) => UpcomingPlanner.within(
    ref.watch(upcomingDaysProvider),
    DateTime.now(),
    upTo: upcomingWeekSplit,
  ),
);

/// "Following week" section (day 8..14).
final followingWeekDaysProvider = Provider<List<UpcomingDay>>(
  (ref) => UpcomingPlanner.within(
    ref.watch(upcomingDaysProvider),
    DateTime.now(),
    from: upcomingWeekSplit + 1,
    upTo: upcomingWindowDays,
  ),
);

/// Pending tasks due in the next 7 days — powers the dashboard preview card.
final nextWeekTaskCountProvider = Provider<int>(
  (ref) => ref
      .watch(nextWeekDaysProvider)
      .fold(0, (sum, day) => sum + day.taskCount),
);

/// Scheduled sessions in the next 7 days — powers the dashboard preview card.
final nextWeekSessionCountProvider = Provider<int>(
  (ref) => ref
      .watch(nextWeekDaysProvider)
      .fold(0, (sum, day) => sum + day.sessionCount),
);

// ── Formatting helpers ──────────────────────────────────────────────────────

/// "2 tasks · 4 sessions" for the dashboard preview card / screen summary.
String formatUpcomingCounts(int tasks, int sessions) {
  final taskPart = tasks == 1 ? '1 task' : '$tasks tasks';
  final sessionPart = sessions == 1 ? '1 session' : '$sessions sessions';
  return '$taskPart · $sessionPart';
}
