/// Reminder lead time before a schedule entry starts.
enum ScheduleReminder { none, m5, m10, m15, m30, h1 }

extension ScheduleReminderX on ScheduleReminder {
  /// Stored value in minutes — `null` means no reminder.
  int? get minutes => switch (this) {
    ScheduleReminder.none => null,
    ScheduleReminder.m5 => 5,
    ScheduleReminder.m10 => 10,
    ScheduleReminder.m15 => 15,
    ScheduleReminder.m30 => 30,
    ScheduleReminder.h1 => 60,
  };

  /// Short label for chips and tiles ("5 min", "1 hour").
  String get label => switch (this) {
    ScheduleReminder.none => 'None',
    ScheduleReminder.m5 => '5 min',
    ScheduleReminder.m10 => '10 min',
    ScheduleReminder.m15 => '15 min',
    ScheduleReminder.m30 => '30 min',
    ScheduleReminder.h1 => '1 hour',
  };

  static ScheduleReminder fromMinutes(int? minutes) => switch (minutes) {
    null => ScheduleReminder.none,
    5 => ScheduleReminder.m5,
    10 => ScheduleReminder.m10,
    15 => ScheduleReminder.m15,
    30 => ScheduleReminder.m30,
    60 => ScheduleReminder.h1,
    _ => ScheduleReminder.none,
  };
}

/// A scheduled block of time on a specific day — lecture, meeting,
/// workout. Compared to tasks, entries have a start AND end time and
/// live on the calendar.
class ScheduleEntry {
  const ScheduleEntry({
    required this.id,
    required this.title,
    required this.categoryId,
    required this.day,
    required this.startTime,
    required this.endTime,
    this.location = '',
    this.reminder = ScheduleReminder.none,
    required this.createdAt,
    this.endsAt,
  });

  final String id;
  final DateTime? endsAt;

  /// Short label shown on tiles and lists.
  final String title;

  /// Optional room / link description.
  final String location;
  final String categoryId;

  /// Date-only day (normalized to midnight).
  final DateTime day;

  /// `HH:mm` 24h bounds of the block.
  final String startTime;
  final String endTime;

  /// Lead time for the (mock) notification — shown as a chip.
  final ScheduleReminder reminder;
  final DateTime createdAt;

  bool get hasLocation => location.isNotEmpty;

  /// Midnight of [dateTime] — comparison helper for date-only math.
  static DateTime dayOf(DateTime dateTime) =>
      DateTime(dateTime.year, dateTime.month, dateTime.day);

  /// Falls on the same calendar day as [target]?
  bool isOnDay(DateTime target) {
    if (endsAt != null) {
      final parts = startTime.split(':');
      final start = DateTime(
        day.year,
        day.month,
        day.day,
        int.parse(parts[0]),
        int.parse(parts[1]),
      );
      final lower = dayOf(target);
      return start.isBefore(DateTime(lower.year, lower.month, lower.day + 1)) &&
          endsAt!.isAfter(lower);
    }
    final a = dayOf(day);
    final b = dayOf(target);
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  /// Falls inside the calendar month that contains [monthAnchor]?
  bool isOnMonth(DateTime monthAnchor) {
    if (endsAt != null) {
      final lower = DateTime(monthAnchor.year, monthAnchor.month);
      final upper = DateTime(monthAnchor.year, monthAnchor.month + 1);
      return day.isBefore(upper) && endsAt!.isAfter(lower);
    }
    final a = dayOf(day);
    final m = dayOf(monthAnchor);
    return a.year == m.year && a.month == m.month;
  }

  /// Chronological order within a day: by start time.
  static int sortCompare(ScheduleEntry a, ScheduleEntry b) =>
      a.startTime.compareTo(b.startTime);

  /// True when [end] is not strictly after [start] (`HH:mm` strings).
  static bool isInvalidRange(String start, String end) {
    if (!_validHHmm(start) || !_validHHmm(end)) return true;
    return end.compareTo(start) <= 0;
  }

  static bool _validHHmm(String value) {
    final parts = value.split(':');
    if (parts.length != 2) return false;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    return h != null && m != null && h >= 0 && h <= 23 && m >= 0 && m <= 59;
  }

  ScheduleEntry copyWith({
    String? title,
    String? location,
    String? categoryId,
    DateTime? day,
    String? startTime,
    String? endTime,
    ScheduleReminder? reminder,
  }) => ScheduleEntry(
    id: id,
    title: title ?? this.title,
    location: location ?? this.location,
    categoryId: categoryId ?? this.categoryId,
    day: day ?? this.day,
    startTime: startTime ?? this.startTime,
    endTime: endTime ?? this.endTime,
    reminder: reminder ?? this.reminder,
    createdAt: createdAt,
    endsAt: endsAt,
  );
}
