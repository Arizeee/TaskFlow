import '../../features/schedule/models/schedule_entry.dart';

/// Data-source contract for schedule entries. Swapping the mock for a real
/// backend later only changes the implementation — UI and providers never
/// touch mock data directly.
abstract class ScheduleRepository {
  /// All entries (order not guaranteed — callers sort).
  Future<List<ScheduleEntry>> fetchEntries();

  /// Persists [entry]; the repository assigns the final id and returns it.
  Future<ScheduleEntry> addEntry(ScheduleEntry entry);

  /// Replaces the stored version of [entry] (matched by id).
  Future<void> updateEntry(ScheduleEntry entry);

  /// Removes the entry with [id]. The UI keeps a copy for Undo.
  Future<void> deleteEntry(String id);

  /// Re-inserts a previously deleted entry unchanged (Undo support).
  Future<void> restoreEntry(ScheduleEntry entry);
}
