import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Background colors a note can have (Google-Keep-style pastels).
/// [NoteColor.defaultColor] renders the regular white surface.
enum NoteColor {
  defaultColor,
  yellow,
  green,
  blue,
  pink,
  purple,
  orange;

  /// Card / form background.
  Color get background => switch (this) {
    NoteColor.defaultColor => AppColors.surface,
    NoteColor.yellow => const Color(0xFFFEF9C3),
    NoteColor.green => const Color(0xFFDCFCE7),
    NoteColor.blue => const Color(0xFFDBEAFE),
    NoteColor.pink => const Color(0xFFFCE7F3),
    NoteColor.purple => const Color(0xFFEDE9FE),
    NoteColor.orange => const Color(0xFFFFEDD5),
  };

  /// Border tone that keeps colored cards inside the design system.
  Color get border => switch (this) {
    NoteColor.defaultColor => AppColors.border,
    _ => background,
  };

  /// Stable storage key (also used in tests and seeds).
  String get storageKey => switch (this) {
    NoteColor.defaultColor => 'default',
    NoteColor.yellow => 'yellow',
    NoteColor.green => 'green',
    NoteColor.blue => 'blue',
    NoteColor.pink => 'pink',
    NoteColor.purple => 'purple',
    NoteColor.orange => 'orange',
  };

  static NoteColor fromKey(String? key) => switch (key) {
    'yellow' => NoteColor.yellow,
    'green' => NoteColor.green,
    'blue' => NoteColor.blue,
    'pink' => NoteColor.pink,
    'purple' => NoteColor.purple,
    'orange' => NoteColor.orange,
    _ => NoteColor.defaultColor,
  };
}

/// A quick, free-form note — title + body + color + pin state.
/// Unlike tasks and schedule entries, notes carry no date logic.
class Note {
  const Note({
    required this.id,
    required this.title,
    required this.body,
    this.color = NoteColor.defaultColor,
    this.isPinned = false,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;

  /// Short heading shown on the card and the form. May be empty —
  /// the body then acts as the whole note.
  final String title;

  /// Multi-line content of the note.
  final String body;
  final NoteColor color;
  final bool isPinned;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get hasTitle => title.trim().isNotEmpty;
  bool get hasBody => body.trim().isNotEmpty;

  /// Case-insensitive match against title and body (search box).
  bool matchesQuery(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return title.toLowerCase().contains(q) || body.toLowerCase().contains(q);
  }

  /// Display order: pinned first, then most recently edited first.
  static int sortCompare(Note a, Note b) {
    if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
    return b.updatedAt.compareTo(a.updatedAt);
  }

  /// True when the note has neither a title nor content — such drafts
  /// are rejected by the form, but the repository stays defensive.
  bool get isEmptyDraft => !hasTitle && !hasBody;

  Note copyWith({
    String? title,
    String? body,
    NoteColor? color,
    bool? isPinned,
    DateTime? updatedAt,
  }) => Note(
    id: id,
    title: title ?? this.title,
    body: body ?? this.body,
    color: color ?? this.color,
    isPinned: isPinned ?? this.isPinned,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}
