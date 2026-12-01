import '../../features/schedule/models/schedule_entry.dart';
import '../repositories/schedule_repository.dart';

/// In-memory schedule store with simulated network latency.
/// Data resets on app restart — persistence arrives in the storage phase.
class MockScheduleRepository implements ScheduleRepository {
  MockScheduleRepository() {
    _seed();
  }

  static const Duration _latency = Duration(milliseconds: 500);

  final List<ScheduleEntry> _entries = [];
  int _nextId = 1;

  DateTime _day(int offset) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day + offset);
  }

  void _seed() {
    _entries.addAll([
      // ── Today (mirrors the previous dashboard preview mock) ──────────────
      ScheduleEntry(
        id: 'sch-1',
        title: 'Data Structures Lecture',
        location: 'Room B-203',
        categoryId: 'cat-study',
        day: _day(0),
        startTime: '08:00',
        endTime: '09:40',
        reminder: ScheduleReminder.m10,
        createdAt: _day(-3),
      ),
      ScheduleEntry(
        id: 'sch-2',
        title: 'Product team stand-up',
        location: 'Google Meet',
        categoryId: 'cat-work',
        day: _day(0),
        startTime: '13:00',
        endTime: '13:30',
        createdAt: _day(-2),
      ),
      ScheduleEntry(
        id: 'sch-3',
        title: 'Gym — upper body',
        location: 'Campus gym',
        categoryId: 'cat-health',
        day: _day(0),
        startTime: '18:30',
        endTime: '19:30',
        createdAt: _day(-2),
      ),
      // ── Tomorrow ─────────────────────────────────────────────────────────
      ScheduleEntry(
        id: 'sch-4',
        title: 'Data Structures Lab',
        location: 'Lab C-101',
        categoryId: 'cat-study',
        day: _day(1),
        startTime: '10:00',
        endTime: '12:00',
        reminder: ScheduleReminder.m15,
        createdAt: _day(-1),
      ),
      ScheduleEntry(
        id: 'sch-5',
        title: 'Design review with mentor',
        location: 'Zoom',
        categoryId: 'cat-work',
        day: _day(1),
        startTime: '15:00',
        endTime: '16:00',
        createdAt: _day(-1),
      ),
      // ── Later this week / month ──────────────────────────────────────────
      ScheduleEntry(
        id: 'sch-6',
        title: 'Study group — normal forms',
        location: 'Central library',
        categoryId: 'cat-study',
        day: _day(3),
        startTime: '19:00',
        endTime: '20:30',
        createdAt: _day(0),
      ),
      ScheduleEntry(
        id: 'sch-7',
        title: 'Organization monthly meeting',
        location: 'Student hall',
        categoryId: 'cat-org',
        day: _day(7),
        startTime: '09:00',
        endTime: '10:30',
        reminder: ScheduleReminder.m30,
        createdAt: _day(-4),
      ),
      ScheduleEntry(
        id: 'sch-8',
        title: 'Morning basketball',
        location: 'Sports center',
        categoryId: 'cat-health',
        day: _day(10),
        startTime: '06:30',
        endTime: '08:00',
        createdAt: _day(-4),
      ),
      // ── Yesterday (past entry for calendar realism) ──────────────────────
      ScheduleEntry(
        id: 'sch-9',
        title: 'Team retrospective',
        location: 'Room A-405',
        categoryId: 'cat-work',
        day: _day(-1),
        startTime: '16:00',
        endTime: '17:00',
        createdAt: _day(-5),
      ),
    ]);
    _nextId = _entries.length + 1;
  }

  Future<void> _delay() => Future.delayed(_latency);

  @override
  Future<List<ScheduleEntry>> fetchEntries() async {
    await _delay();
    return List.of(_entries);
  }

  @override
  Future<ScheduleEntry> addEntry(ScheduleEntry entry) async {
    await _delay();
    final created = ScheduleEntry(
      id: 'sch-${_nextId++}',
      title: entry.title,
      location: entry.location,
      categoryId: entry.categoryId,
      day: entry.day,
      startTime: entry.startTime,
      endTime: entry.endTime,
      reminder: entry.reminder,
      createdAt: DateTime.now(),
    );
    _entries.add(created);
    return created;
  }

  @override
  Future<void> updateEntry(ScheduleEntry entry) async {
    await _delay();
    final index = _entries.indexWhere((e) => e.id == entry.id);
    if (index == -1) throw StateError('Schedule entry ${entry.id} not found');
    _entries[index] = entry;
  }

  @override
  Future<void> deleteEntry(String id) async {
    await _delay();
    _entries.removeWhere((e) => e.id == id);
  }

  @override
  Future<void> restoreEntry(ScheduleEntry entry) async {
    await _delay();
    _entries.removeWhere((e) => e.id == entry.id); // avoid duplicates
    _entries.add(entry);
  }
}
