import '../../../core/network/api_client.dart';
import '../../../core/network/data_revision.dart';
import '../../auth/providers/auth_provider.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../data/repositories/api_repositories.dart';
import '../../../data/repositories/schedule_repository.dart';
import '../models/schedule_entry.dart';

/// Single source of schedule data — swap the mock implementation here and
/// every screen (schedule tab, dashboard agenda) follows automatically.
final scheduleRepositoryProvider = Provider<ScheduleRepository>(
  (ref) => ApiScheduleRepository(ref.watch(apiClientProvider)),
);

/// All schedule entries, loaded from the repository. Every CRUD method
/// delegates to the repository first, then mirrors the result into state.
class ScheduleNotifier extends AsyncNotifier<List<ScheduleEntry>> {
  @override
  Future<List<ScheduleEntry>> build() {
    final user = ref.watch(authProvider);
    if (user == null) return Future.value([]);
    return ref.watch(scheduleRepositoryProvider).fetchEntries();
  }

  List<ScheduleEntry> get _current =>
      state.valueOrNull ?? const <ScheduleEntry>[];
  Future<void> reload() async {
    final userId = ref.read(authProvider)?.id;
    final items = await ref.read(scheduleRepositoryProvider).fetchEntries();
    if (userId != ref.read(authProvider)?.id) return;
    state = AsyncData(items);
    ref.read(dataRevisionProvider.notifier).state++;
  }

  Future<ScheduleEntry> add(ScheduleEntry draft) async {
    final created = await ref.read(scheduleRepositoryProvider).addEntry(draft);
    await reload();
    return created;
  }

  Future<void> save(ScheduleEntry item) async {
    await ref.read(scheduleRepositoryProvider).updateEntry(item);
    await reload();
  }

  Future<ScheduleEntry> remove(String id) async {
    final item = _current.firstWhere((e) => e.id == id);
    await ref.read(scheduleRepositoryProvider).deleteEntry(id);
    await reload();
    return item;
  }

  Future<void> restore(ScheduleEntry item) async =>
      throw const ApiException('Penghapusan tidak dapat dibatalkan.');
}

final scheduleEntriesProvider =
    AsyncNotifierProvider<ScheduleNotifier, List<ScheduleEntry>>(
      ScheduleNotifier.new,
    );

// ── UI selection state ───────────────────────────────────────────────────────

/// The day whose agenda is shown under the calendar (midnight-normalized).
final selectedDayProvider = StateProvider<DateTime>(
  (ref) => ScheduleEntry.dayOf(DateTime.now()),
);

/// First day of the month the calendar is displaying.
final visibleMonthProvider = StateProvider<DateTime>((ref) {
  final now = ScheduleEntry.dayOf(DateTime.now());
  return DateTime(now.year, now.month);
});

// ── Derived selectors ────────────────────────────────────────────────────────

/// Entries falling in the calendar's visible month (drives the day dots).
final monthEntriesProvider = Provider<List<ScheduleEntry>>((ref) {
  final entries = ref.watch(scheduleEntriesProvider).valueOrNull ?? const [];
  final month = ref.watch(visibleMonthProvider);
  return entries.where((e) => e.isOnMonth(month)).toList();
});

/// Entries on the selected day, ordered by start time.
final selectedDayEntriesProvider = Provider<List<ScheduleEntry>>((ref) {
  final entries = ref.watch(scheduleEntriesProvider).valueOrNull ?? const [];
  final day = ref.watch(selectedDayProvider);
  final onDay = entries.where((e) => e.isOnDay(day)).toList()
    ..sort(ScheduleEntry.sortCompare);
  return onDay;
});

/// Entries on the actual today — powers the dashboard agenda card.
final todayScheduleEntriesProvider = Provider<List<ScheduleEntry>>((ref) {
  final entries = ref.watch(scheduleEntriesProvider).valueOrNull ?? const [];
  final today = ScheduleEntry.dayOf(DateTime.now());
  final onDay = entries.where((e) => e.isOnDay(today)).toList()
    ..sort(ScheduleEntry.sortCompare);
  return onDay;
});

/// Count of entries per day in the visible month — for calendar dots.
final monthEntryCountByDayProvider =
    Provider<Map<DateTime, List<ScheduleEntry>>>((ref) {
      final monthEntries = ref.watch(monthEntriesProvider);
      final map = <DateTime, List<ScheduleEntry>>{};
      final month = ref.watch(visibleMonthProvider);
      final lastDay = DateTime(month.year, month.month + 1, 0).day;
      for (var day = 1; day <= lastDay; day++) {
        final key = DateTime(month.year, month.month, day);
        final entries = monthEntries.where((e) => e.isOnDay(key)).toList();
        if (entries.isNotEmpty) map[key] = entries;
      }
      return map;
    });

// ── Date/time formatting helpers ─────────────────────────────────────────────

/// "November 2026" for the calendar header.
String formatMonthLabel(DateTime month) =>
    DateFormat('MMMM yyyy').format(month);

/// "Monday, November 9" for the selected-day agenda header.
String formatDayHeading(DateTime day) => DateFormat('EEEE, MMMM d').format(day);

/// `HH:mm` 24h → `2:00 PM` display label.
String formatScheduleTime(String hhmm) {
  final parts = hhmm.split(':');
  final hour = int.tryParse(parts.isNotEmpty ? parts[0] : '');
  final minute = int.tryParse(parts.length > 1 ? parts[1] : '');
  if (hour == null || minute == null || hour > 23 || minute > 59) return hhmm;
  final period = hour >= 12 ? 'PM' : 'AM';
  var h12 = hour % 12;
  if (h12 == 0) h12 = 12;
  return '$h12:${minute.toString().padLeft(2, '0')} $period';
}
