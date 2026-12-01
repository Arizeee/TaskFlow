import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../models/note.dart';

/// Row of color swatches for the note form — every [NoteColor] option
/// with a check mark on the active one.
class NoteColorPicker extends StatelessWidget {
  const NoteColorPicker({
    super.key,
    required this.selected,
    required this.onSelect,
  });

  final NoteColor selected;
  final ValueChanged<NoteColor> onSelect;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final option in NoteColor.values)
          _Swatch(
            option: option,
            selected: selected == option,
            onTap: () => onSelect(option),
          ),
      ],
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final NoteColor option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: Key('note-color-${option.storageKey}'),
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: option.background,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: selected
            ? const Icon(
                Icons.check_rounded,
                size: 18,
                color: AppColors.primary,
              )
            : null,
      ),
    );
  }
}
