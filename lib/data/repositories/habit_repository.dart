import '../../features/habits/models/habit.dart';

/// Data-source contract for habits. Swapping the mock for a real backend
/// later only changes the implementation — UI and providers never touch
/// mock data directly.
abstract class HabitRepository {
  /// All habits (order not guaranteed — callers sort).
  Future<List<Habit>> fetchHabits();

  /// Persists [habit]; the repository assigns the final id and returns it.
  Future<Habit> addHabit(Habit habit);

  /// Replaces the stored version of [habit] (matched by id).
  Future<void> updateHabit(Habit habit);

  /// Removes the habit with [id]. The UI keeps a copy for Undo.
  Future<void> deleteHabit(String id);

  /// Re-inserts a previously deleted habit unchanged (Undo support).
  Future<void> restoreHabit(Habit habit);
}
