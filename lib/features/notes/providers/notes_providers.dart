import '../../../core/network/api_client.dart';
import '../../../core/network/data_revision.dart';
import '../../auth/providers/auth_provider.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/repositories/api_repositories.dart';
import '../../../data/repositories/note_repository.dart';
import '../models/note.dart';

/// Single source of note data — swap the mock implementation here and
/// every screen (notes tab) follows automatically.
final noteRepositoryProvider = Provider<NoteRepository>(
  (ref) => ApiNoteRepository(ref.watch(apiClientProvider)),
);

/// All notes, loaded from the repository. Every CRUD method delegates to
/// the repository first, then mirrors the result into state.
class NotesNotifier extends AsyncNotifier<List<Note>> {
  final _busy = <String>{};
  @override
  Future<List<Note>> build() {
    final user = ref.watch(authProvider);
    if (user == null) return Future.value([]);
    return ref.watch(noteRepositoryProvider).fetchNotes();
  }

  List<Note> get _current => state.valueOrNull ?? const <Note>[];
  Future<void> reload() async {
    final userId = ref.read(authProvider)?.id;
    final items = await ref.read(noteRepositoryProvider).fetchNotes();
    if (userId != ref.read(authProvider)?.id) return;
    state = AsyncData(items);
    ref.read(dataRevisionProvider.notifier).state++;
  }

  Future<Note> add(Note draft) async {
    final created = await ref.read(noteRepositoryProvider).addNote(draft);
    await reload();
    return created;
  }

  Future<void> save(Note item) async {
    await ref.read(noteRepositoryProvider).updateNote(item);
    await reload();
  }

  Future<Note> remove(String id) async {
    final item = _current.firstWhere((e) => e.id == id);
    await ref.read(noteRepositoryProvider).deleteNote(id);
    await reload();
    return item;
  }

  Future<void> restore(Note item) async =>
      throw const ApiException('Penghapusan tidak dapat dibatalkan.');
  Future<void> togglePin(String id) async {
    if (!_busy.add(id)) return;
    try {
      final item = _current.firstWhere((e) => e.id == id);
      await ref
          .read(apiClientProvider)
          .request(
            'PATCH',
            '/notes/$id/pin',
            data: {'is_pinned': !item.isPinned},
          );
      await reload();
    } finally {
      _busy.remove(id);
    }
  }
}

final notesProvider = AsyncNotifierProvider<NotesNotifier, List<Note>>(
  NotesNotifier.new,
);

// ── UI selection state ───────────────────────────────────────────────────────

/// Live query of the search box ("" when unused).
final noteSearchQueryProvider = StateProvider<String>((ref) => '');

// ── Derived selectors ────────────────────────────────────────────────────────

/// Notes visible under the current search query, pinned-first ordering.
final visibleNotesProvider = Provider<List<Note>>((ref) {
  final notes = ref.watch(notesProvider).valueOrNull ?? const <Note>[];
  final query = ref.watch(noteSearchQueryProvider);
  final matched = notes.where((n) => n.matchesQuery(query)).toList();
  matched.sort(Note.sortCompare);
  return matched;
});

/// Pinned subset of [visibleNotesProvider].
final pinnedVisibleNotesProvider = Provider<List<Note>>(
  (ref) => ref.watch(visibleNotesProvider).where((n) => n.isPinned).toList(),
);

/// Un-pinned subset of [visibleNotesProvider].
final otherVisibleNotesProvider = Provider<List<Note>>(
  (ref) => ref.watch(visibleNotesProvider).where((n) => !n.isPinned).toList(),
);

// ── Formatting helpers ──────────────────────────────────────────────────────

/// "Edited today", "Edited yesterday" or "Edited Nov 12" for card footers.
String formatNoteEdited(DateTime updatedAt, {DateTime? now}) {
  final reference = _dayOf(now ?? DateTime.now());
  final target = _dayOf(updatedAt);
  final diff = target.difference(reference).inDays;
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final label = diff == 0
      ? 'today'
      : diff == -1
      ? 'yesterday'
      : '${months[target.month - 1]} ${target.day}';
  return 'Edited $label';
}

DateTime _dayOf(DateTime dt) => DateTime(dt.year, dt.month, dt.day);
