/// Priority of a task — drives the badge color and list sorting.
enum TaskPriority { high, medium, low }

extension TaskPriorityX on TaskPriority {
  String get label => switch (this) {
    TaskPriority.high => 'High',
    TaskPriority.medium => 'Medium',
    TaskPriority.low => 'Low',
  };
}

/// Filters available on the Tasks tab.
enum TaskFilter { all, today, upcoming, done }

extension TaskFilterX on TaskFilter {
  String get label => switch (this) {
    TaskFilter.all => 'All',
    TaskFilter.today => 'Today',
    TaskFilter.upcoming => 'Upcoming',
    TaskFilter.done => 'Done',
  };
}

/// A single task — the core entity of TaskFlow.
///
/// Dates are stored date-only (midnight-normalized); an optional [dueTime]
/// in `HH:mm` (24h) adds a precise deadline. [categoryId] references a
/// `TaskCategory` managed by the Categories feature.
class Task {
  const Task({
    required this.id,
    required this.title,
    required this.categoryId,
    required this.priority,
    required this.dueDate,
    this.description = '',
    this.dueTime,
    this.isDone = false,
    required this.createdAt,
    this.completedAt,
    this.hasDeadline = true,
    this.apiStatus = 'pending',
    this.startDate,
  });

  final String id;
  final bool hasDeadline;
  final String apiStatus;
  final String? startDate;

  /// Short summary shown in list tiles and the dashboard.
  final String title;

  /// Optional longer explanation, edited in the task form.
  final String description;
  final String categoryId;
  final TaskPriority priority;

  /// Date-only deadline (normalized to midnight).
  final DateTime dueDate;

  /// `HH:mm` 24h time or null when the task has no specific hour.
  final String? dueTime;
  final bool isDone;
  final DateTime createdAt;
  final DateTime? completedAt;

  bool get hasTime => dueTime != null && dueTime!.isNotEmpty;

  /// Midnight of [dateTime] — comparison helper for date-only math.
  static DateTime dayOf(DateTime dateTime) =>
      DateTime(dateTime.year, dateTime.month, dateTime.day);

  /// Same calendar day as [day]?
  bool isDueOn(DateTime day) {
    if (!hasDeadline) return false;
    final a = dayOf(dueDate);
    final b = dayOf(day);
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  /// Pending task whose deadline has passed.
  bool isOverdue(DateTime now) =>
      hasDeadline && !isDone && dayOf(dueDate).isBefore(dayOf(now));

  /// Pending tasks first, then by due date and time.
  static int sortCompare(Task a, Task b) {
    if (a.isDone != b.isDone) return a.isDone ? 1 : -1;
    final byDate = Task.dayOf(a.dueDate).compareTo(Task.dayOf(b.dueDate));
    if (byDate != 0) return byDate;
    return (a.dueTime ?? '99:99').compareTo(b.dueTime ?? '99:99');
  }

  Task copyWith({
    String? title,
    String? description,
    String? categoryId,
    TaskPriority? priority,
    DateTime? dueDate,
    String? dueTime,
    bool clearTime = false,
    bool? isDone,
    DateTime? completedAt,
    bool clearCompletedAt = false,
  }) => Task(
    id: id,
    title: title ?? this.title,
    description: description ?? this.description,
    categoryId: categoryId ?? this.categoryId,
    priority: priority ?? this.priority,
    dueDate: dueDate ?? this.dueDate,
    dueTime: clearTime ? null : (dueTime ?? this.dueTime),
    isDone: isDone ?? this.isDone,
    createdAt: createdAt,
    hasDeadline: hasDeadline,
    apiStatus: apiStatus,
    startDate: startDate,
    completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
  );
}
