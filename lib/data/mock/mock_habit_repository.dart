import '../../features/habits/models/habit.dart';
import '../repositories/habit_repository.dart';

/// In-memory habit store with simulated network latency.
/// Data resets on app restart — persistence arrives in the storage phase.
///
/// Seed check-in histories are generated relative to *now* so streaks
/// stay alive: `h-1` carries a 12-day streak (including today), which is
/// exactly what the dashboard's "Day streak" stat shows.
class MockHabitRepository implements HabitRepository {
  MockHabitRepository() {
    _seed();
  }

  static const Duration _latency = Duration(milliseconds: 500);

  final List<Habit> _habits = [];
  int _nextId = 1;

  void _seed() {
    final now = DateTime.now();

    Habit build(
      String name,
      String description, {
      required HabitIcon icon,
      required HabitAccent accent,
      required int targetDaysPerWeek,
      required int createdDaysAgo,
      required Set<String> completedDates,
    }) => Habit(
      id: 'habit-${_nextId++}',
      name: name,
      description: description,
      icon: icon,
      accent: accent,
      targetDaysPerWeek: targetDaysPerWeek,
      createdAt: now.subtract(Duration(days: createdDaysAgo)),
      completedDates: completedDates,
    );

    _habits.addAll([
      // Anchor streak — matches the dashboard's "12" Day streak stat.
      build(
        '30-minute morning run',
        'Keep the heart rate up before classes start.',
        icon: HabitIcon.run,
        accent: HabitAccent.red,
        targetDaysPerWeek: 5,
        createdDaysAgo: 24,
        // Last 12 days, today included → current streak 12.
        completedDates: Habit.lastDayKeys(12, now),
      ),
      // Not checked in today — walks from yesterday → streak 8.
      build(
        'Read 20 pages before bed',
        'Wind down with a book instead of the phone.',
        icon: HabitIcon.book,
        accent: HabitAccent.violet,
        targetDaysPerWeek: 7,
        createdDaysAgo: 30,
        completedDates: Habit.lastDayKeys(8, now, includeToday: false),
      ),
      build(
        'Drink 8 glasses of water',
        'A bottle per lecture block keeps the focus sharp.',
        icon: HabitIcon.water,
        accent: HabitAccent.blue,
        targetDaysPerWeek: 7,
        createdDaysAgo: 40,
        completedDates: Habit.lastDayKeys(10, now),
      ),
      // Today done + 3-day run, with an older 2-day run further back.
      build(
        'Journal before bed',
        'Three lines about the day — wins, worries, plans.',
        icon: HabitIcon.journal,
        accent: HabitAccent.teal,
        targetDaysPerWeek: 4,
        createdDaysAgo: 18,
        completedDates: {
          ...Habit.lastDayKeys(4, now),
          ...Habit.lastDayKeys(2, now.subtract(const Duration(days: 9))),
        },
      ),
      // Partial-week habit: Mon/Wed/Fri-ish pattern, today still open.
      build(
        'No social media before noon',
        'Mornings belong to deep work, not the feed.',
        icon: HabitIcon.meditate,
        accent: HabitAccent.green,
        targetDaysPerWeek: 5,
        createdDaysAgo: 15,
        completedDates: {
          ...Habit.lastDayKeys(1, now.subtract(const Duration(days: 1))),
          ...Habit.lastDayKeys(2, now.subtract(const Duration(days: 3))),
          ...Habit.lastDayKeys(1, now.subtract(const Duration(days: 5))),
          ...Habit.lastDayKeys(3, now.subtract(const Duration(days: 8))),
        },
      ),
      // Zero history — shows the "Start today" empty-streak state.
      build(
        'Stretch after every workout',
        'Five minutes of mobility keeps the legs fresh.',
        icon: HabitIcon.eat,
        accent: HabitAccent.amber,
        targetDaysPerWeek: 3,
        createdDaysAgo: 2,
        completedDates: {},
      ),
    ]);
    _nextId = _habits.length + 1;
  }

  Future<void> _delay() => Future.delayed(_latency);

  @override
  Future<List<Habit>> fetchHabits() async {
    await _delay();
    return List.of(_habits);
  }

  @override
  Future<Habit> addHabit(Habit habit) async {
    await _delay();
    final id = 'habit-${_nextId++}';
    final created = Habit(
      id: id,
      name: habit.name,
      description: habit.description,
      icon: habit.icon,
      accent: habit.accent,
      targetDaysPerWeek: habit.targetDaysPerWeek,
      createdAt: DateTime.now(),
      completedDates: habit.completedDates,
    );
    _habits.add(created);
    return created;
  }

  @override
  Future<void> updateHabit(Habit habit) async {
    await _delay();
    final index = _habits.indexWhere((h) => h.id == habit.id);
    if (index == -1) throw StateError('Habit ${habit.id} not found');
    _habits[index] = habit;
  }

  @override
  Future<void> deleteHabit(String id) async {
    await _delay();
    _habits.removeWhere((h) => h.id == id);
  }

  @override
  Future<void> restoreHabit(Habit habit) async {
    await _delay();
    _habits.removeWhere((h) => h.id == habit.id); // avoid duplicates
    _habits.add(habit);
  }
}
