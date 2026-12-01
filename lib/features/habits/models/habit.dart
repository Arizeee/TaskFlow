import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Accent colors a habit can carry. Values mirror the shared category
/// palette so the app stays visually consistent; each accent also has a
/// soft background tone for icon bubbles and week dots.
enum HabitAccent {
  blue,
  violet,
  teal,
  amber,
  red,
  green;

  Color get color => switch (this) {
    HabitAccent.blue => AppColors.categoryPalette[0], // #2563EB
    HabitAccent.violet => AppColors.categoryPalette[1], // #7C3AED
    HabitAccent.teal => AppColors.categoryPalette[2], // #0D9488
    HabitAccent.amber => AppColors.categoryPalette[3], // #F59E0B
    HabitAccent.red => AppColors.categoryPalette[4], // #EF4444
    HabitAccent.green => AppColors.categoryPalette[6], // #16A34A
  };

  Color get soft => switch (this) {
    HabitAccent.blue => AppColors.primarySoft, // #EFF6FF
    HabitAccent.violet => const Color(0xFFF3E8FF),
    HabitAccent.teal => const Color(0xFFCCFBF1),
    HabitAccent.amber => AppColors.warningSoft, // #FEF3C7
    HabitAccent.red => AppColors.dangerSoft, // #FEE2E2
    HabitAccent.green => AppColors.successSoft, // #DCFCE7
  };

  /// Stable storage key (also used in tests, seeds and the color picker).
  String get storageKey => switch (this) {
    HabitAccent.blue => 'blue',
    HabitAccent.violet => 'violet',
    HabitAccent.teal => 'teal',
    HabitAccent.amber => 'amber',
    HabitAccent.red => 'red',
    HabitAccent.green => 'green',
  };

  static HabitAccent fromKey(String? key) => switch (key) {
    'violet' => HabitAccent.violet,
    'teal' => HabitAccent.teal,
    'amber' => HabitAccent.amber,
    'red' => HabitAccent.red,
    'green' => HabitAccent.green,
    _ => HabitAccent.blue,
  };
}

/// Recognizable icons offered to a habit — stored as a stable key so
/// seeds, tests and (later) persistence never depend on IconData.
enum HabitIcon {
  run(Icons.directions_run_rounded),
  book(Icons.menu_book_rounded),
  water(Icons.water_drop_rounded),
  journal(Icons.edit_note_rounded),
  study(Icons.psychology_rounded),
  meditate(Icons.self_improvement_rounded),
  sleep(Icons.bedtime_rounded),
  eat(Icons.restaurant_rounded),
  save(Icons.savings_rounded),
  music(Icons.music_note_rounded);

  const HabitIcon(this.data);

  final IconData data;

  String get storageKey => switch (this) {
    HabitIcon.run => 'run',
    HabitIcon.book => 'book',
    HabitIcon.water => 'water',
    HabitIcon.journal => 'journal',
    HabitIcon.study => 'study',
    HabitIcon.meditate => 'meditate',
    HabitIcon.sleep => 'sleep',
    HabitIcon.eat => 'eat',
    HabitIcon.save => 'save',
    HabitIcon.music => 'music',
  };

  static HabitIcon fromKey(String? key) => switch (key) {
    'book' => HabitIcon.book,
    'water' => HabitIcon.water,
    'journal' => HabitIcon.journal,
    'study' => HabitIcon.study,
    'meditate' => HabitIcon.meditate,
    'sleep' => HabitIcon.sleep,
    'eat' => HabitIcon.eat,
    'save' => HabitIcon.save,
    'music' => HabitIcon.music,
    _ => HabitIcon.run,
  };
}

/// A recurring habit the user checks in on daily. Completion history is
/// stored as ISO-like `yyyy-MM-dd` day keys — dates carry no time part,
/// so streak math stays trivial and timezone-proof within the app.
class Habit {
  const Habit({
    required this.id,
    required this.name,
    this.description = '',
    this.icon = HabitIcon.run,
    this.accent = HabitAccent.blue,
    this.targetDaysPerWeek = 7,
    required this.createdAt,
    this.completedDates = const <String>{},
    this.serverCurrentStreak,
    this.serverBestStreak,
    this.frequency = 'daily',
    this.todayStatus = 'not_checked_in',
  });

  final String id;
  final int? serverCurrentStreak;
  final int? serverBestStreak;
  final String frequency;
  final String todayStatus;
  final String name;

  /// Optional motivation line shown on the card and the form.
  final String description;
  final HabitIcon icon;
  final HabitAccent accent;

  /// How many days per week the user aims to check in (1–7).
  final int targetDaysPerWeek;
  final DateTime createdAt;

  /// Completed day keys (`yyyy-MM-dd`).
  final Set<String> completedDates;

  // ── Day keys ──────────────────────────────────────────────────────────────

  /// Canonical key for [day] — zero-padded `yyyy-MM-dd`.
  static String dayKey(DateTime day) {
    final m = day.month.toString().padLeft(2, '0');
    final d = day.day.toString().padLeft(2, '0');
    return '${day.year.toString().padLeft(4, '0')}-$m-$d';
  }

  static DateTime parseKey(String key) {
    final parts = key.split('-');
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  /// Midnight of [day] (strips any time component).
  static DateTime dayOf(DateTime day) => DateTime(day.year, day.month, day.day);

  // ── Check-in state ────────────────────────────────────────────────────────

  bool isDoneOn(DateTime day) => completedDates.contains(dayKey(day));

  /// Returns a copy with [day]'s check-in flipped — the core toggle used
  /// by both the habit card and the form.
  Habit withToggled(DateTime day) {
    final next = Set<String>.of(completedDates);
    if (!next.remove(dayKey(day))) next.add(dayKey(day));
    return copyWith(completedDates: next);
  }

  // ── Streaks ───────────────────────────────────────────────────────────────

  /// Consecutive completed days ending at [reference]. An unchecked
  /// *today* does not break the streak (the day isn't over yet) — the
  /// count then walks backward from yesterday instead. A completed today
  /// counts toward the streak.
  int currentStreak(DateTime reference) {
    if (serverCurrentStreak != null) return serverCurrentStreak!;
    var day = dayOf(reference);
    if (!isDoneOn(day)) day = day.subtract(const Duration(days: 1));
    var streak = 0;
    while (isDoneOn(day)) {
      streak++;
      day = day.subtract(const Duration(days: 1));
    }
    return streak;
  }

  /// Longest consecutive run anywhere in the completion history.
  int bestStreak() {
    if (serverBestStreak != null) return serverBestStreak!;
    if (completedDates.isEmpty) return 0;
    final days = completedDates.map(parseKey).toList()..sort();
    var best = 1;
    var run = 1;
    for (var i = 1; i < days.length; i++) {
      run = days[i].difference(days[i - 1]).inDays == 1 ? run + 1 : 1;
      if (run > best) best = run;
    }
    return best;
  }

  // ── Weekly view ───────────────────────────────────────────────────────────

  /// Completion flags for the week containing [reference], Monday-first
  /// (index 0 = Monday … 6 = Sunday). Days in the future return false.
  List<bool> weekPattern(DateTime reference) {
    final ref = dayOf(reference);
    final monday = ref.subtract(Duration(days: ref.weekday - 1));
    return [
      for (var i = 0; i < 7; i++) isDoneOn(monday.add(Duration(days: i))),
    ];
  }

  /// Check-ins done this week (Monday-first, counting only up to today).
  int weekDoneCount(DateTime reference) {
    final pattern = weekPattern(reference);
    final todayIndex = dayOf(reference).weekday - 1;
    var count = 0;
    for (var i = 0; i <= todayIndex && i < 7; i++) {
      if (pattern[i]) count++;
    }
    return count;
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  /// Convenience helper for tests and seeds: builds the day keys for the
  /// last [n] days ending at [reference] (inclusive when [includeToday]).
  static Set<String> lastDayKeys(
    int n,
    DateTime reference, {
    bool includeToday = true,
  }) {
    final start = dayOf(reference)
        .subtract(Duration(days: includeToday ? n - 1 : n));
    return {for (var i = 0; i < n; i++) dayKey(start.add(Duration(days: i)))};
  }

  Habit copyWith({
    String? frequency,
    String? name,
    String? description,
    HabitIcon? icon,
    HabitAccent? accent,
    int? targetDaysPerWeek,
    Set<String>? completedDates,
  }) => Habit(
    id: id,
    name: name ?? this.name,
    description: description ?? this.description,
    icon: icon ?? this.icon,
    accent: accent ?? this.accent,
    targetDaysPerWeek: targetDaysPerWeek ?? this.targetDaysPerWeek,
    createdAt: createdAt,
    serverCurrentStreak: serverCurrentStreak,
    serverBestStreak: serverBestStreak,
    frequency: frequency ?? this.frequency,
    todayStatus: todayStatus,
    completedDates: completedDates ?? this.completedDates,
  );
}
