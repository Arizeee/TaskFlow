import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../schedule/providers/schedule_providers.dart';
import '../../schedule/models/schedule_entry.dart';
import '../../habits/providers/habits_providers.dart';

/// Today's agenda blocks — now derived from the schedule repository.
/// (Replaces the static preview mock used before Phase 5.)
final todayAgendaProvider = Provider<List<ScheduleEntry>>(
  (ref) => ref.watch(todayScheduleEntriesProvider),
);

/// Best habit streak, displayed on the stats row. Derived live from the
/// habits repository since Phase 7 — checking a habit in (or off) updates
/// the dashboard instantly, just like toggling tasks does.
final topStreakProvider = Provider<int>(
  (ref) => ref.watch(topHabitStreakProvider),
);
