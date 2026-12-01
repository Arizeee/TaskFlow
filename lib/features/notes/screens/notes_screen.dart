import '../../../shared/widgets/api_feedback.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/empty_state.dart';
import '../models/note.dart';
import '../providers/notes_providers.dart';
import '../widgets/note_card.dart';

/// Notes tab: search box + pinned / other sections as a two-column
/// grid of colored cards. All data comes from [notesProvider].
class NotesScreen extends ConsumerWidget {
  const NotesScreen({super.key});

  void _openForm(BuildContext context, {String? noteId}) => context.push(
    noteId == null ? AppRoutes.newNote : AppRoutes.editNotePath(noteId),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notesAsync = ref.watch(notesProvider);
    final query = ref.watch(noteSearchQueryProvider);
    final pinned = ref.watch(pinnedVisibleNotesProvider);
    final others = ref.watch(otherVisibleNotesProvider);
    final searching = query.trim().isNotEmpty;

    if (notesAsync.hasError) {
      return Scaffold(
        body: ApiFailure(
          error: notesAsync.error,
          retry: () => ref.invalidate(notesProvider),
        ),
      );
    }
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        key: const Key('notes-fab'),
        heroTag: 'notes-fab',
        tooltip: 'New note',
        onPressed: () => _openForm(context),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.surface,
        shape: const CircleBorder(),
        child: const Icon(Icons.edit_note_rounded, size: 28),
      ),
      body: SafeArea(
        child: notesAsync.isLoading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.xl,
                  AppSpacing.lg,
                  AppSpacing.xxxl,
                ),
                children: [
                  Text('Notes', style: AppTextStyles.headlineLarge),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Quick thoughts, references and checklists.',
                    style: AppTextStyles.caption,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  TextField(
                    key: const Key('notes-search'),
                    onChanged: (value) =>
                        ref.read(noteSearchQueryProvider.notifier).state =
                            value,
                    decoration: const InputDecoration(
                      hintText: 'Search notes',
                      prefixIcon: Icon(Icons.search_rounded, size: 20),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  if (pinned.isEmpty && others.isEmpty)
                    AppCard(
                      child: EmptyState(
                        icon: Icons.sticky_note_2_outlined,
                        title: searching ? 'No matching notes' : 'No notes yet',
                        message: searching
                            ? 'Nothing matches "$query". Try another keyword.'
                            : 'Capture a thought, a checklist or a reference. '
                                  'Tap the button to write your first note.',
                      ),
                    )
                  else ...[
                    if (searching) ...[
                      Text(
                        'Results',
                        key: const Key('notes-results-header'),
                        style: AppTextStyles.titleLarge,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        '${pinned.length + others.length} '
                        '${pinned.length + others.length == 1 ? 'note' : 'notes'}',
                        style: AppTextStyles.caption,
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ] else if (pinned.isNotEmpty) ...[
                      const _SectionHeader(
                        keyText: 'notes-pinned-header',
                        icon: Icons.push_pin_rounded,
                        label: 'Pinned',
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    if (pinned.isNotEmpty)
                      _NoteGrid(
                        notes: pinned,
                        onOpen: (id) => _openForm(context, noteId: id),
                        onTogglePin: (id) => apiAction(
                          context,
                          () => ref.read(notesProvider.notifier).togglePin(id),
                        ),
                      ),
                    if (others.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xl),
                      _SectionHeader(
                        keyText: 'notes-others-header',
                        icon: Icons.sticky_note_2_outlined,
                        label: searching ? 'More results' : 'Others',
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _NoteGrid(
                        notes: others,
                        onOpen: (id) => _openForm(context, noteId: id),
                        onTogglePin: (id) => apiAction(
                          context,
                          () => ref.read(notesProvider.notifier).togglePin(id),
                        ),
                      ),
                    ],
                  ],
                ],
              ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.keyText,
    required this.icon,
    required this.label,
  });

  final String keyText;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: AppSpacing.xs + 2),
        Text(label, key: Key(keyText), style: AppTextStyles.titleLarge),
      ],
    );
  }
}

class _NoteGrid extends StatelessWidget {
  const _NoteGrid({
    required this.notes,
    required this.onOpen,
    required this.onTogglePin,
  });

  final List<Note> notes;
  final void Function(String id) onOpen;
  final void Function(String id) onTogglePin;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: AppSpacing.md,
        crossAxisSpacing: AppSpacing.md,
        childAspectRatio: 0.82,
      ),
      itemCount: notes.length,
      itemBuilder: (context, index) {
        final note = notes[index];
        return NoteCard(
          key: Key('note-card-${note.id}'),
          note: note,
          onOpen: () => onOpen(note.id),
          onTogglePin: () => onTogglePin(note.id),
        );
      },
    );
  }
}
