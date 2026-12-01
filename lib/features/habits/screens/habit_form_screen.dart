import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/app_submit_button.dart';
import '../../../shared/widgets/app_text_form_field.dart';
import '../../../shared/widgets/api_feedback.dart';
import '../models/habit.dart';
import '../providers/habits_providers.dart';

/// Create (habitId == null) / edit (habitId set) form for a habit.
/// Full-screen route pushed above the navigation shell.
class HabitFormScreen extends ConsumerStatefulWidget {
  const HabitFormScreen({super.key, this.habitId});

  final String? habitId;

  @override
  ConsumerState<HabitFormScreen> createState() => _HabitFormScreenState();
}

class _HabitFormScreenState extends ConsumerState<HabitFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;

  late HabitIcon _icon;
  late HabitAccent _accent;
  int _targetDays = 7;
  bool _initialized = false;
  bool _busy = false;
  String _frequency = 'daily';

  bool get _isEdit => widget.habitId != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _descriptionController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  /// Prefills from the stored habit on first build of edit mode.
  void _initFromHabit(Habit habit) {
    _nameController.text = habit.name;
    _descriptionController.text = habit.description;
    _icon = habit.icon;
    _accent = habit.accent;
    _targetDays = habit.targetDaysPerWeek;
    _frequency = habit.frequency;
    _initialized = true;
  }

  Future<void> _save() async {
    if (_busy) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final name = _nameController.text.trim();
      final description = _descriptionController.text.trim();

      final notifier = ref.read(habitsProvider.notifier);
      if (_isEdit) {
        final original = (ref.read(habitsProvider).valueOrNull ?? [])
            .firstWhere((h) => h.id == widget.habitId);
        await notifier.save(
          original.copyWith(
            name: name,
            description: description,
            icon: _icon,
            accent: _accent,
            targetDaysPerWeek: _targetDays,
            frequency: _frequency,
          ),
        );
      } else {
        await notifier.add(
          Habit(
            id: 'draft',
            name: name,
            description: description,
            icon: _icon,
            accent: _accent,
            targetDaysPerWeek: _targetDays,
            frequency: _frequency,
            createdAt: DateTime.now(),
          ),
        );
      }

      if (!mounted) return;
      // Capture the messenger first, then pop: after the form route is gone
      // only the shell's Scaffold remains, so the snackbar renders exactly
      // once (a root messenger duplicates into every registered Scaffold).
      final messenger = ScaffoldMessenger.of(context);
      context.pop();
      messenger.showSnackBar(
        SnackBar(content: Text(_isEdit ? 'Habit updated.' : 'Habit created.')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    if (_busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: AppRadius.card),
        title: const Text('Delete this habit?'),
        content: const Text(
          'This habit and its check-in history will be permanently removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    try {
      await ref.read(habitsProvider.notifier).remove(widget.habitId!);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      context.pop();
      messenger.showSnackBar(SnackBar(content: const Text('Habit deleted.')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final habitsAsync = ref.watch(habitsProvider);
    if (_isEdit && habitsAsync.hasError) {
      return Scaffold(
        appBar: AppBar(title: const Text('Edit Habit')),
        body: ApiFailure(
          error: habitsAsync.error,
          retry: () => ref.invalidate(habitsProvider),
        ),
      );
    }

    // One-time prefill in edit mode once the habit data is available.
    if (_isEdit && !_initialized && habitsAsync.hasValue) {
      final matches = habitsAsync.value!.where((h) => h.id == widget.habitId);
      if (matches.isNotEmpty) _initFromHabit(matches.first);
      if (matches.isEmpty) {
        return Scaffold(
          appBar: AppBar(title: const Text('Edit Habit')),
          body: const Center(child: Text('Habit not found.')),
        );
      }
    }
    if (!_isEdit && !_initialized) {
      _icon = HabitIcon.run;
      _accent = HabitAccent.blue;
      _targetDays = 7;
      _initialized = true;
    }
    if (!_initialized) {
      // Edit mode but repository still loading — brief spinner.
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text(_isEdit ? 'Edit Habit' : 'New Habit')),
      body: AbsorbPointer(
        absorbing: _busy,
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xxxl,
            ),
            children: [
              AppTextFormField(
                key: const Key('field-habit-name'),
                label: 'Habit name',
                hint: 'e.g. Read 20 pages before bed',
                controller: _nameController,
                prefixIcon: Icons.event_repeat_rounded,
                textCapitalization: TextCapitalization.sentences,
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Please enter a habit name'
                    : null,
              ),
              const SizedBox(height: AppSpacing.lg),
              AppTextFormField(
                key: const Key('field-habit-description'),
                label: 'Why it matters (optional)',
                hint: 'A short motivation line for the card',
                controller: _descriptionController,
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: AppSpacing.xl),
              Text('Icon', style: AppTextStyles.titleSmall),
              const SizedBox(height: AppSpacing.md),
              HabitIconPicker(
                selected: _icon,
                accent: _accent,
                onSelect: (value) => setState(() => _icon = value),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text('Color', style: AppTextStyles.titleSmall),
              const SizedBox(height: AppSpacing.md),
              HabitAccentPicker(
                selected: _accent,
                onSelect: (value) => setState(() => _accent = value),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text('Weekly target', style: AppTextStyles.titleSmall),
              const SizedBox(height: AppSpacing.md),
              HabitTargetPicker(
                selected: _targetDays,
                onSelect: (value) => setState(() {
                  _targetDays = value;
                  _frequency = value == 7 ? 'daily' : 'weekly';
                }),
              ),
              const SizedBox(height: AppSpacing.xxl),
              AppSubmitButton(
                key: const Key('form-habit-save'),
                label: _isEdit ? 'Save Changes' : 'Create Habit',
                onPressed: _save,
              ),
              if (_isEdit) ...[
                const SizedBox(height: AppSpacing.md),
                TextButton.icon(
                  key: const Key('form-habit-delete'),
                  onPressed: _busy ? null : () => apiAction(context, _delete),
                  icon: const Icon(Icons.delete_outline_rounded, size: 20),
                  label: const Text('Delete Habit'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.danger,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Weekly target chips — "Every day" plus day counts 6 down to 1.
class HabitTargetPicker extends StatelessWidget {
  const HabitTargetPicker({
    super.key,
    required this.selected,
    required this.onSelect,
  });

  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final days in const [7, 6, 5, 4, 3, 2, 1])
          ChoiceChip(
            key: Key('habit-target-$days'),
            label: Text(
              days == 7
                  ? 'Every day'
                  : days == 1
                  ? '1 day'
                  : '$days days',
            ),
            selected: selected == days,
            onSelected: (_) => onSelect(days),
            labelStyle: AppTextStyles.caption.copyWith(
              color: selected == days
                  ? AppColors.surface
                  : AppColors.textSecondary,
            ),
            selectedColor: AppColors.primary,
            backgroundColor: AppColors.background,
            side: const BorderSide(color: AppColors.border),
            showCheckmark: false,
          ),
      ],
    );
  }
}

/// Row of icon choices for the habit — the selected one sits on the
/// accent-colored bubble, the rest on soft neutral surfaces.
class HabitIconPicker extends StatelessWidget {
  const HabitIconPicker({
    super.key,
    required this.selected,
    required this.accent,
    required this.onSelect,
  });

  final HabitIcon selected;
  final HabitAccent accent;
  final ValueChanged<HabitIcon> onSelect;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final option in HabitIcon.values)
          GestureDetector(
            key: Key('habit-icon-${option.storageKey}'),
            onTap: () => onSelect(option),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: option == selected ? accent.color : AppColors.background,
                shape: BoxShape.circle,
                border: Border.all(
                  color: option == selected ? accent.color : AppColors.border,
                  width: option == selected ? 2 : 1,
                ),
              ),
              child: Icon(
                option.data,
                size: 22,
                color: option == selected
                    ? AppColors.surface
                    : AppColors.textSecondary,
              ),
            ),
          ),
      ],
    );
  }
}

/// Row of accent color swatches with a check mark on the active one.
class HabitAccentPicker extends StatelessWidget {
  const HabitAccentPicker({
    super.key,
    required this.selected,
    required this.onSelect,
  });

  final HabitAccent selected;
  final ValueChanged<HabitAccent> onSelect;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final option in HabitAccent.values)
          GestureDetector(
            key: Key('habit-color-${option.storageKey}'),
            onTap: () => onSelect(option),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: option.color,
                shape: BoxShape.circle,
                border: Border.all(
                  color: option == selected
                      ? AppColors.textPrimary
                      : Colors.transparent,
                  width: 2,
                ),
              ),
              child: option == selected
                  ? const Icon(
                      Icons.check_rounded,
                      size: 18,
                      color: AppColors.surface,
                    )
                  : null,
            ),
          ),
      ],
    );
  }
}
