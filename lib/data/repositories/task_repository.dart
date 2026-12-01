import '../../features/tasks/models/task.dart';

/// Data-source contract for tasks. UI and providers never touch mock data
/// directly — swapping [MockTaskRepository] for a real backend later only
/// changes this implementation.
abstract class TaskRepository {
  /// All tasks, newest activity last (order is not guaranteed — callers sort).
  Future<List<Task>> fetchTasks();

  /// Persists [task]; the repository assigns the final id and returns it.
  Future<Task> addTask(Task task);

  /// Replaces the stored version of [task] (matched by id).
  Future<void> updateTask(Task task);

  /// Removes the task with [id]. The UI keeps a copy for Undo.
  Future<void> deleteTask(String id);

  /// Re-inserts a previously deleted task unchanged (Undo support).
  Future<void> restoreTask(Task task);
}
