import 'package:intl/intl.dart';

import '../../core/network/api_client.dart';
import '../../features/tasks/models/task.dart';
import '../../features/notes/models/note.dart';
import '../../features/schedule/models/schedule_entry.dart';
import '../../features/habits/models/habit.dart';
import 'task_repository.dart';
import 'note_repository.dart';
import 'schedule_repository.dart';
import 'habit_repository.dart';

Task taskFromApi(Map<String, dynamic> j) => Task(
  id: j['id'].toString(),
  title: j['title'] as String,
  description: j['description'] as String? ?? '',
  categoryId: j['category_id']?.toString() ?? '',
  priority: TaskPriority.values.byName(j['priority'] as String),
  dueDate: j['deadline'] == null
      ? DateTime(9999)
      : DateTime.parse(j['deadline'] as String),
  hasDeadline: j['deadline'] != null,
  startDate: j['start_date'] as String?,
  apiStatus: j['status'] as String,
  isDone: j['status'] == 'completed',
  createdAt: DateTime.parse(j['created_at'] as String).toLocal(),
);

Note noteFromApi(Map<String, dynamic> j) => Note(
  id: j['id'].toString(),
  title: j['title'] as String,
  body: j['content'] as String,
  color: NoteColor.fromKey(j['color'] as String?),
  isPinned: j['is_pinned'] as bool,
  createdAt: DateTime.parse(j['created_at'] as String).toLocal(),
  updatedAt: DateTime.parse(j['updated_at'] as String).toLocal(),
);

ScheduleEntry scheduleFromApi(Map<String, dynamic> j) {
  final start = DateTime.parse(j['start_datetime'] as String).toLocal();
  final end = DateTime.parse(j['end_datetime'] as String).toLocal();
  final reminder = j['reminder_at'] == null
      ? null
      : DateTime.parse(j['reminder_at'] as String);
  return ScheduleEntry(
    id: j['id'].toString(),
    title: j['title'] as String,
    endsAt: end,
    categoryId: j['category_id']?.toString() ?? '',
    location: j['description'] as String? ?? '',
    day: start,
    startTime: DateFormat('HH:mm').format(start),
    endTime: DateFormat('HH:mm').format(end),
    reminder: ScheduleReminderX.fromMinutes(
      reminder == null ? null : start.difference(reminder).inMinutes,
    ),
    createdAt: DateTime.parse(j['created_at'] as String).toLocal(),
  );
}

class ApiTaskRepository implements TaskRepository {
  ApiTaskRepository(this.api);
  final ApiClient api;
  @override
  Future<List<Task>> fetchTasks() async =>
      (await api.all('/tasks')).map(taskFromApi).toList();
  Map<String, dynamic> _body(Task t) => {
    'title': t.title,
    'description': t.description.isEmpty ? null : t.description,
    'category_id': int.tryParse(t.categoryId),
    'start_date': t.startDate,
    'deadline': t.hasDeadline
        ? DateFormat('yyyy-MM-dd').format(t.dueDate)
        : null,
    'priority': t.priority.name,
    'status': t.isDone
        ? 'completed'
        : (t.apiStatus == 'completed' ? 'pending' : t.apiStatus),
  };
  @override
  Future<Task> addTask(Task task) async =>
      taskFromApi(await api.object('POST', '/tasks', data: _body(task)));
  @override
  Future<void> updateTask(Task task) async {
    await api.object('PUT', '/tasks/${task.id}', data: _body(task));
  }

  @override
  Future<void> deleteTask(String id) async {
    await api.request('DELETE', '/tasks/$id');
  }

  @override
  Future<void> restoreTask(Task task) async =>
      throw const ApiException('Penghapusan permanen tidak dapat dibatalkan.');
}

class ApiNoteRepository implements NoteRepository {
  ApiNoteRepository(this.api);
  final ApiClient api;
  @override
  Future<List<Note>> fetchNotes() async =>
      (await api.all('/notes')).map(noteFromApi).toList();
  @override
  Future<Note> addNote(Note note) async => noteFromApi(
    await api.object(
      'POST',
      '/notes',
      data: {
        'title': note.title,
        'content': note.body,
        'color': note.color.storageKey,
        'is_pinned': note.isPinned,
      },
    ),
  );
  @override
  Future<void> updateNote(Note note) async {
    final current = await api.object('GET', '/notes/${note.id}');
    await api.object(
      'PUT',
      '/notes/${note.id}',
      data: {
        'task_id': current['task_id'],
        'title': note.title,
        'content': note.body,
        'color': note.color.storageKey,
        'is_pinned': note.isPinned,
      },
    );
  }

  @override
  Future<void> deleteNote(String id) async {
    await api.request('DELETE', '/notes/$id');
  }

  @override
  Future<void> restoreNote(Note note) async =>
      throw const ApiException('Penghapusan permanen tidak dapat dibatalkan.');
}

class ApiScheduleRepository implements ScheduleRepository {
  ApiScheduleRepository(this.api);
  final ApiClient api;
  @override
  Future<List<ScheduleEntry>> fetchEntries() async =>
      (await api.all('/schedules')).map(scheduleFromApi).toList();
  Map<String, dynamic> _body(ScheduleEntry e) {
    final date = DateFormat('yyyy-MM-dd').format(e.day);
    final start = DateTime.parse('${date}T${e.startTime}:00');
    final end = DateTime.parse('${date}T${e.endTime}:00');
    String utc(DateTime d) =>
        DateFormat('yyyy-MM-dd HH:mm:ss').format(d.toUtc());
    return {
      'title': e.title,
      'category_id': int.tryParse(e.categoryId),
      'description': e.location.isEmpty ? null : e.location,
      'task_id': null,
      'start_datetime': utc(start),
      'end_datetime': utc(end),
      'reminder_at': e.reminder.minutes == null
          ? null
          : utc(start.subtract(Duration(minutes: e.reminder.minutes!))),
    };
  }

  @override
  Future<ScheduleEntry> addEntry(ScheduleEntry entry) async => scheduleFromApi(
    await api.object('POST', '/schedules', data: _body(entry)),
  );
  @override
  Future<void> updateEntry(ScheduleEntry entry) async {
    final current = await api.object('GET', '/schedules/${entry.id}');
    final body = _body(entry)..['task_id'] = current['task_id'];
    await api.object('PUT', '/schedules/${entry.id}', data: body);
  }

  @override
  Future<void> deleteEntry(String id) async {
    await api.request('DELETE', '/schedules/$id');
  }

  @override
  Future<void> restoreEntry(ScheduleEntry entry) async =>
      throw const ApiException('Penghapusan permanen tidak dapat dibatalkan.');
}

class ApiHabitRepository implements HabitRepository {
  ApiHabitRepository(this.api);
  final ApiClient api;
  Future<Habit> _habit(Map<String, dynamic> j) async {
    final stats = await api.object('GET', '/habits/${j['id']}/statistics');
    final days = (stats['weekly_overview'] as List).cast<Map>();
    return Habit(
      id: j['id'].toString(),
      name: j['name'] as String,
      accent: HabitAccent.fromKey(j['color'] as String?),
      icon: HabitIcon.fromKey(j['icon'] as String?),
      description: j['description'] as String? ?? '',
      targetDaysPerWeek: (j['target_per_week'] as num).toInt(),
      frequency: j['frequency'] as String,
      todayStatus: stats['today_status'] as String,
      serverCurrentStreak: (stats['current_streak'] as num).toInt(),
      serverBestStreak: (stats['best_streak'] as num).toInt(),
      createdAt: DateTime.parse(j['created_at'] as String),
      completedDates: days
          .where((d) => d['status'] == 'completed')
          .map((d) => d['date'] as String)
          .toSet(),
    );
  }

  @override
  Future<List<Habit>> fetchHabits() async {
    final rows = await api.all('/habits');
    final result = <Habit>[];
    // Bound concurrent requests to avoid flooding the local PHP server.
    for (var i = 0; i < rows.length; i += 4) {
      result.addAll(await Future.wait(rows.skip(i).take(4).map(_habit)));
    }
    return result;
  }

  Map<String, dynamic> _body(Habit h) => {
    'name': h.name,
    'color': h.accent.storageKey,
    'icon': h.icon.storageKey,
    'description': h.description,
    'frequency': h.targetDaysPerWeek == 7 ? h.frequency : 'weekly',
    'target_per_week': h.targetDaysPerWeek,
  };
  @override
  Future<Habit> addHabit(Habit habit) async =>
      _habit(await api.object('POST', '/habits', data: _body(habit)));
  @override
  Future<void> updateHabit(Habit habit) async {
    await api.object('PUT', '/habits/${habit.id}', data: _body(habit));
  }

  @override
  Future<void> deleteHabit(String id) async {
    await api.request('DELETE', '/habits/$id');
  }

  @override
  Future<void> restoreHabit(Habit habit) async => throw const ApiException(
    'Riwayat habit yang dihapus tidak dapat dipulihkan.',
  );
}
