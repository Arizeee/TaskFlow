import '../../features/notes/models/note.dart';

/// Data-source contract for notes. Swapping the mock for a real backend
/// later only changes the implementation — UI and providers never touch
/// mock data directly.
abstract class NoteRepository {
  /// All notes (order not guaranteed — callers sort).
  Future<List<Note>> fetchNotes();

  /// Persists [note]; the repository assigns the final id and returns it.
  Future<Note> addNote(Note note);

  /// Replaces the stored version of [note] (matched by id).
  Future<void> updateNote(Note note);

  /// Removes the note with [id]. The UI keeps a copy for Undo.
  Future<void> deleteNote(String id);

  /// Re-inserts a previously deleted note unchanged (Undo support).
  Future<void> restoreNote(Note note);
}
