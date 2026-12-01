import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_typography.dart';
import '../models/note.dart';
import '../providers/notes_providers.dart';

/// A note in the tab's grid: colored background, optional title,
/// body preview, pin indicator and an "Edited …" footer.
/// Tap opens the edit form (wired by the parent screen).
class NoteCard extends StatelessWidget {
  const NoteCard({
    super.key,
    required this.note,
    this.onOpen,
    this.onTogglePin,
  });

  final Note note;
  final VoidCallback? onOpen;
  final VoidCallback? onTogglePin;

  @override
  Widget build(BuildContext context) {
    final heading = note.hasTitle
        ? note.title
        : note.body.split('\n').first; // body-only note: first line leads

    return InkWell(
      onTap: onOpen,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: note.color.background,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: note.color.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    heading,
                    style: AppTextStyles.titleSmall.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                _PinButton(note: note, onTogglePin: onTogglePin),
              ],
            ),
            if (note.hasBody) ...[
              const SizedBox(height: AppSpacing.xs),
              Expanded(
                child: Text(
                  note.body,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  maxLines: 6,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            Text(
              formatNoteEdited(note.updatedAt),
              style: AppTextStyles.caption.copyWith(
                color: AppColors.textDisabled,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small pin toggle anchored on the card corner. Rendered dimmed when
/// the note is not pinned so the filled pin reads as an active state.
class _PinButton extends StatelessWidget {
  const _PinButton({required this.note, this.onTogglePin});

  final Note note;
  final VoidCallback? onTogglePin;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: onTogglePin != null ? Key('note-pin-${note.id}') : null,
      onTap: onTogglePin,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xs),
        child: Icon(
          note.isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
          size: 16,
          color: note.isPinned ? AppColors.primary : AppColors.textDisabled,
        ),
      ),
    );
  }
}
