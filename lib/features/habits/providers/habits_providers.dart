import '../../../core/network/api_client.dart';
import '../../../core/network/data_revision.dart';
import '../../auth/providers/auth_provider.dart';

import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/repositories/api_repositories.dart';
import '../../../data/repositories/habit_repository.dart';
import '../models/habit.dart';

/// Single source of habit data — swap the mock implementation here and
/// every screen (habits tab, dashboard streak) follows automatically.
final habitRepositoryProvider = Provider<HabitRepository>(
  (ref) => ApiHabitRepository(ref.watch(apiClientProvider)),
);

/// All habits, loaded from the repository. Every CRUD method delegates to
/// the repository first, then mirrors the result into state.
class HabitsNotifier extends AsyncNotifier<List<Habit>> {
  final _busy = <String>{};
  @override
  Future<List<Habit>> build() {
    final user = ref.watch(authProvider);
    if (user == null) return Future.value([]);
    return ref.watch(habitRepositoryProvider).fetchHabits();
  }

  List<Habit> get _current => state.valueOrNull ?? const <Habit>[];
  Future<void> reload() async {
    final userId = ref.read(authProvider)?.id;
    final items = await ref.read(habitRepositoryProvider).fetchHabits();
    if (userId != ref.read(authProvider)?.id) return;
    state = AsyncData(items);
    ref.read(dataRevisionProvider.notifier).state++;
  }

  Future<Habit> add(Habit draft) async {
    final created = await ref.read(habitRepositoryProvider).addHabit(draft);
    await reload();
    return created;
  }

  Future<void> save(Habit item) async {
    await ref.read(habitRepositoryProvider).updateHabit(item);
    await reload();
  }

  Future<Habit> remove(String id) async {
    final item = _current.firstWhere((e) => e.id == id);
    await ref.read(habitRepositoryProvider).deleteHabit(id);
    await reload();
    return item;
  }

  Future<void> restore(Habit item) async =>
      throw const ApiException('Penghapusan tidak dapat dibatalkan.');
  Future<void> toggleDay(String id, {DateTime? day}) async {
    if (!_busy.add(id)) return;
    try {
      final item = _current.firstWhere((e) => e.id == id);
      if (item.todayStatus != 'not_checked_in') {
        throw const ApiException(
          'Check-in hari ini sudah tercatat dan tidak dapat dibatalkan.',
        );
      }
      await ref
          .read(apiClientProvider)
          .request(
            'POST',
            '/habits/$id/check-in',
            data: {
              'status': 'completed',
              if (day != null) 'checkin_date': Habit.dayKey(day.toUtc()),
            },
          );
      await reload();
    } finally {
      _busy.remove(id);
    }
  }
}

final habitsProvider = AsyncNotifierProvider<HabitsNotifier, List<Habit>>(
  HabitsNotifier.new,
);

// ── Derived selectors ────────────────────────────────────────────────────────

/// Habits ordered for the tab list: habits still open today come first,
/// then by current streak (longest first) as the secondary key.
final visibleHabitsProvider = Provider<List<Habit>>((ref) {
  final habits = ref.watch(habitsProvider).valueOrNull ?? const <Habit>[];
  final now = DateTime.now().toUtc();
  final sorted = [...habits]
    ..sort((a, b) {
      final aDone = a.isDoneOn(now);
      final bDone = b.isDoneOn(now);
      if (aDone != bDone) return aDone ? 1 : -1; // pending first
      final byStreak = b.currentStreak(now).compareTo(a.currentStreak(now));
      if (byStreak != 0) return byStreak;
      return a.createdAt.compareTo(b.createdAt);
    });
  return sorted;
});

/// Check-ins completed today across all habits.
final doneTodayCountProvider = Provider<int>((ref) {
  final habits = ref.watch(habitsProvider).valueOrNull ?? const <Habit>[];
  final today = DateTime.now().toUtc();
  return habits.where((h) => h.isDoneOn(today)).length;
});

/// The best current streak across all habits — powers the dashboard's
/// "Day streak" stat (replaces the Phase 3 static mock). Named
/// `topHabitStreakProvider` so the dashboard provider can re-export it
/// under the historical `topStreakProvider` name without a clash.
final topHabitStreakProvider = Provider<int>((ref) {
  final habits = ref.watch(habitsProvider).valueOrNull ?? const <Habit>[];
  if (habits.isEmpty) return 0;
  final now = DateTime.now().toUtc();
  return habits
      .where((h) => h.frequency == 'daily')
      .map((h) => h.currentStreak(now))
      .fold(0, math.max);
});

// ── Formatting helpers ──────────────────────────────────────────────────────

/// "12-day streak" / "Start today" for the habit card footer.
String formatStreak(int streak) =>
    streak > 0 ? '$streak-day streak' : 'Start today';
