import '../../features/tasks/models/task.dart';
import '../repositories/task_repository.dart';

/// In-memory task store with simulated network latency.
/// Data resets on app restart — persistence arrives in the storage phase.
class MockTaskRepository implements TaskRepository {
  MockTaskRepository() {
    _seed();
  }

  static const Duration _latency = Duration(milliseconds: 500);

  final List<Task> _tasks = [];
  int _nextId = 1;

  DateTime _day(int offset) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day + offset);
  }

  void _seed() {
    _tasks.addAll([
      Task(
        id: 't-1',
        title: 'Finish ERD assignment for Database course',
        description:
            'Chapters 1–4 plus the normalization diagram. Submit via LMS.',
        categoryId: 'cat-study',
        priority: TaskPriority.high,
        dueDate: _day(0),
        dueTime: '14:00',
        createdAt: _day(-2),
      ),
      Task(
        id: 't-2',
        title: 'Review pull request #24 from the team',
        categoryId: 'cat-work',
        priority: TaskPriority.medium,
        dueDate: _day(0),
        dueTime: '16:30',
        createdAt: _day(-1),
      ),
      Task(
        id: 't-3',
        title: 'Buy groceries for the week',
        categoryId: 'cat-personal',
        priority: TaskPriority.low,
        dueDate: _day(0),
        dueTime: '19:00',
        createdAt: _day(-1),
      ),
      Task(
        id: 't-4',
        title: '30-minute morning run',
        categoryId: 'cat-health',
        priority: TaskPriority.medium,
        dueDate: _day(0),
        dueTime: '06:30',
        isDone: true,
        createdAt: _day(-1),
        completedAt: _day(0).add(const Duration(hours: 7)),
      ),
      Task(
        id: 't-5',
        title: 'Submit scholarship application form',
        description: 'Attach the transcript and two recommendation letters.',
        categoryId: 'cat-study',
        priority: TaskPriority.high,
        dueDate: _day(-1),
        dueTime: '23:59',
        createdAt: _day(-5),
      ),
      Task(
        id: 't-6',
        title: 'Prepare slides for Monday stand-up',
        categoryId: 'cat-work',
        priority: TaskPriority.medium,
        dueDate: _day(1),
        dueTime: '09:00',
        createdAt: _day(0),
      ),
      Task(
        id: 't-7',
        title: 'Call grandmother',
        categoryId: 'cat-personal',
        priority: TaskPriority.low,
        dueDate: _day(3),
        createdAt: _day(-3),
      ),
      Task(
        id: 't-8',
        title: 'Water the plants',
        categoryId: 'cat-personal',
        priority: TaskPriority.low,
        dueDate: _day(-2),
        isDone: true,
        createdAt: _day(-4),
        completedAt: _day(-2).add(const Duration(hours: 8)),
      ),
    ]);
    _nextId = _tasks.length + 1;
  }

  Future<void> _delay() => Future.delayed(_latency);

  @override
  Future<List<Task>> fetchTasks() async {
    await _delay();
    return List.of(_tasks);
  }

  @override
  Future<Task> addTask(Task task) async {
    await _delay();
    final created = Task(
      id: 't-${_nextId++}',
      title: task.title,
      description: task.description,
      categoryId: task.categoryId,
      priority: task.priority,
      dueDate: task.dueDate,
      dueTime: task.dueTime,
      isDone: task.isDone,
      createdAt: DateTime.now(),
      completedAt: task.completedAt,
    );
    _tasks.add(created);
    return created;
  }

  @override
  Future<void> updateTask(Task task) async {
    await _delay();
    final index = _tasks.indexWhere((t) => t.id == task.id);
    if (index == -1) throw StateError('Task ${task.id} not found');
    _tasks[index] = task;
  }

  @override
  Future<void> deleteTask(String id) async {
    await _delay();
    _tasks.removeWhere((t) => t.id == id);
  }

  @override
  Future<void> restoreTask(Task task) async {
    await _delay();
    _tasks.removeWhere((t) => t.id == task.id); // avoid duplicates
    _tasks.add(task);
  }
}
