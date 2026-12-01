import '../../features/notes/models/note.dart';
import '../repositories/note_repository.dart';

/// In-memory note store with simulated network latency.
/// Data resets on app restart — persistence arrives in the storage phase.
class MockNoteRepository implements NoteRepository {
  MockNoteRepository() {
    _seed();
  }

  static const Duration _latency = Duration(milliseconds: 500);

  final List<Note> _notes = [];
  int _nextId = 1;

  DateTime _ago(Duration delta) => DateTime.now().subtract(delta);

  void _seed() {
    _notes.addAll([
      Note(
        id: 'note-1',
        title: 'Database normal forms cheat sheet',
        body:
            '1NF — atomic values, no repeating groups.\n'
            '2NF — 1NF + no partial dependency on a composite key.\n'
            '3NF — 2NF + no transitive dependency (non-key → non-key).\n'
            'BCNF — every determinant is a candidate key.\n'
            'Remember: "the key, the whole key, and nothing but the key".',
        color: NoteColor.yellow,
        isPinned: true,
        createdAt: _ago(const Duration(days: 12)),
        updatedAt: _ago(const Duration(hours: 5)),
      ),
      Note(
        id: 'note-2',
        title: 'Scholarship documents checklist',
        body:
            '· Transcript (ask the registrar, takes 3 days)\n'
            '· Recommendation letter from Dr. Wijaya\n'
            '· Motivation letter — draft saved in Docs\n'
            '· ID card scan + photo 3x4\n'
            'Deadline: submit before the end of the month.',
        color: NoteColor.green,
        isPinned: true,
        createdAt: _ago(const Duration(days: 6)),
        updatedAt: _ago(const Duration(hours: 26)),
      ),
      Note(
        id: 'note-3',
        title: 'Web research — React vs Vue for the portfolio',
        body:
            'React: bigger ecosystem, more job posts, hooks feel natural.\n'
            'Vue: gentler learning curve, single-file components are tidy.\n'
            'Decision: build the portfolio in React to double as practice '
            'for the internship stack.',
        color: NoteColor.blue,
        createdAt: _ago(const Duration(days: 4)),
        updatedAt: _ago(const Duration(hours: 49)),
      ),
      Note(
        id: 'note-4',
        title: 'Gym split — upper / lower',
        body:
            'Mon — upper: bench 4x8, row 4x8, OHP 3x10, curls 3x12\n'
            'Tue — lower: squat 4x8, RDL 3x10, lunges 3x12, calf 4x15\n'
            'Repeat Thu / Fri. Cardio on Saturday morning with the run.',
        color: NoteColor.orange,
        createdAt: _ago(const Duration(days: 9)),
        updatedAt: _ago(const Duration(days: 3)),
      ),
      Note(
        id: 'note-5',
        title: 'Ideas for the organization fair booth',
        body:
            '· Quiz wheel with small prizes\n'
            '· Photo corner with the org banner\n'
            '· Live demo of last semester projects\n'
            'Ask for the hall layout before ordering the backdrop.',
        color: NoteColor.purple,
        createdAt: _ago(const Duration(days: 2)),
        updatedAt: _ago(const Duration(days: 2)),
      ),
      Note(
        id: 'note-6',
        title: 'Grocery list',
        body:
            'Eggs, oat milk, chicken breast, broccoli, rice, bananas, '
            'coffee beans. Compare prices — the market is cheaper for '
            'produce this week.',
        createdAt: _ago(const Duration(days: 1)),
        updatedAt: _ago(const Duration(hours: 20)),
      ),
      Note(
        id: 'note-7',
        title: 'Book recommendations from the mentor',
        body:
            '· "Designing Data-Intensive Applications" — read after finals\n'
            '· "Atomic Habits" — 15 minutes before bed\n'
            '· "The Pragmatic Programmer" — keep on the desk',
        color: NoteColor.pink,
        createdAt: _ago(const Duration(days: 15)),
        updatedAt: _ago(const Duration(days: 5)),
      ),
      Note(
        id: 'note-8',
        title: 'Mentor session — key takeaways',
        body:
            'Focus the portfolio on two deep projects instead of many '
            'shallow ones. Ship the task manager first — it already shows '
            'state management. Prepare questions about clean architecture '
            'for the next session.',
        createdAt: _ago(const Duration(days: 3)),
        updatedAt: _ago(const Duration(hours: 72)),
      ),
    ]);
    _nextId = _notes.length + 1;
  }

  Future<void> _delay() => Future.delayed(_latency);

  @override
  Future<List<Note>> fetchNotes() async {
    await _delay();
    return List.of(_notes);
  }

  @override
  Future<Note> addNote(Note note) async {
    await _delay();
    final created = Note(
      id: 'note-${_nextId++}',
      title: note.title,
      body: note.body,
      color: note.color,
      isPinned: note.isPinned,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    _notes.add(created);
    return created;
  }

  @override
  Future<void> updateNote(Note note) async {
    await _delay();
    final index = _notes.indexWhere((n) => n.id == note.id);
    if (index == -1) throw StateError('Note ${note.id} not found');
    _notes[index] = note;
  }

  @override
  Future<void> deleteNote(String id) async {
    await _delay();
    _notes.removeWhere((n) => n.id == id);
  }

  @override
  Future<void> restoreNote(Note note) async {
    await _delay();
    _notes.removeWhere((n) => n.id == note.id); // avoid duplicates
    _notes.add(note);
  }
}
