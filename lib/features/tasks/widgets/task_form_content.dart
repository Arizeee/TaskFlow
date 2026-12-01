import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/repositories/category_catalog.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_date_time_field.dart';
import '../../../shared/widgets/app_submit_button.dart';

/// Task-specific presentation; API loading and mutations stay in the form owner.
class TaskFormContent extends StatelessWidget {
  const TaskFormContent({
    super.key,
    required this.title,
    required this.description,
    required this.start,
    required this.deadline,
    required this.categoryId,
    required this.priority,
    required this.status,
    required this.editing,
    required this.onCategory,
    required this.onPriority,
    required this.onStatus,
    required this.onSave,
    required this.onDelete,
    this.onSuggest,
  });

  final TextEditingController title, description, start, deadline;
  final String categoryId, priority, status;
  final bool editing;
  final ValueChanged<String> onCategory, onPriority, onStatus;
  final Future<void> Function() onSave, onDelete;
  final Future<void> Function()? onSuggest;

  static const statuses = {
    'pending': 'Pending',
    'in_progress': 'In Progress',
    'completed': 'Completed',
  };
  static const priorities = {'high': 'High', 'medium': 'Medium', 'low': 'Low'};
  Color _priorityColor(String value) => switch (value) {
    'high' => AppColors.danger,
    'medium' => AppColors.warning,
    _ => AppColors.success,
  };

  Widget _section(String heading, String subtitle, List<Widget> children) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(heading, style: AppTextStyles.titleMedium),
              const SizedBox(height: 4),
              Text(subtitle, style: AppTextStyles.caption),
              const SizedBox(height: 20),
              ...children,
            ],
          ),
        ),
      );

  String? _validateDate(String? value, {bool isDeadline = false}) {
    if (value == null || value.isEmpty) return null;
    try {
      final parsed = DateFormat('yyyy-MM-dd').parseStrict(value);
      if (isDeadline &&
          start.text.isNotEmpty &&
          parsed.isBefore(DateFormat('yyyy-MM-dd').parseStrict(start.text))) {
        return 'Deadline tidak boleh sebelum tanggal mulai.';
      }
    } on FormatException {
      return 'Pilih tanggal yang valid.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final category = CategoryCatalog.byId(categoryId);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            AnimatedBuilder(
              animation: Listenable.merge([title, deadline]),
              builder: (context, _) => Container(
                margin: const EdgeInsets.only(bottom: 24),
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: category.color.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: category.color.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      status == 'completed'
                          ? Icons.task_alt_rounded
                          : Icons.checklist_rounded,
                      size: 32,
                      color: category.color,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(category.name, style: AppTextStyles.caption),
                          const SizedBox(height: 6),
                          Text(
                            title.text.trim().isEmpty
                                ? 'Satu langkah menuju tujuanmu'
                                : title.text.trim(),
                            style: AppTextStyles.titleLarge,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 12,
                            runSpacing: 6,
                            children: [
                              Text(
                                '${priorities[priority]} priority',
                                style: AppTextStyles.caption.copyWith(
                                  color: _priorityColor(priority),
                                ),
                              ),
                              Text(
                                statuses[status] ?? status,
                                style: AppTextStyles.caption,
                              ),
                              Text(
                                deadline.text.isEmpty
                                    ? 'Tanpa deadline'
                                    : 'Deadline ${deadline.text}',
                                style: AppTextStyles.caption,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _section(
              'Detail task',
              'Mulai dari hal yang ingin kamu selesaikan.',
              [
                TextFormField(
                  controller: title,
                  maxLength: 255,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Judul task',
                    hintText: 'Apa yang perlu diselesaikan?',
                    prefixIcon: Icon(Icons.edit_outlined),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Judul wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: description,
                  maxLength: 10000,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi (opsional)',
                    hintText: 'Tambahkan detail atau langkah pengerjaan…',
                  ),
                ),
                const SizedBox(height: 16),
                Text('Kategori & warna', style: AppTextStyles.titleSmall),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final item in CategoryCatalog.all)
                      ChoiceChip(
                        label: Text(item.name),
                        selected: item.id == categoryId,
                        avatar: CircleAvatar(
                          radius: 5,
                          backgroundColor: item.color,
                        ),
                        selectedColor: item.color.withValues(alpha: 0.15),
                        onSelected: (_) => onCategory(item.id),
                      ),
                  ],
                ),
                if (onSuggest != null)
                  TextButton.icon(
                    onPressed: onSuggest,
                    icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                    label: const Text('Sarankan kategori'),
                  ),
              ],
            ),
            _section(
              'Prioritas & progres',
              'Tentukan fokus dan catat perkembangan task.',
              [
                Text('Prioritas', style: AppTextStyles.titleSmall),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final item in priorities.entries)
                      ChoiceChip(
                        label: Text(item.value),
                        avatar: Icon(
                          Icons.flag_rounded,
                          size: 18,
                          color: _priorityColor(item.key),
                        ),
                        selected: priority == item.key,
                        selectedColor: _priorityColor(item.key)
                            .withValues(alpha: 0.14),
                        onSelected: (_) => onPriority(item.key),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                Text('Status pengerjaan', style: AppTextStyles.titleSmall),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final item in statuses.entries)
                      ChoiceChip(
                        label: Text(item.value),
                        selected: status == item.key,
                        selectedColor: AppColors.primarySoft,
                        onSelected: (_) => onStatus(item.key),
                      ),
                  ],
                ),
              ],
            ),
            _section(
              'Waktu pengerjaan',
              'Atur tanggal mulai dan deadline, atau biarkan kosong.',
              [
                LayoutBuilder(
                  builder: (context, box) {
                    final fields = [
                      AppDateTimeField(
                        controller: start,
                        label: 'Tanggal mulai',
                        optional: true,
                        validator: _validateDate,
                      ),
                      AppDateTimeField(
                        controller: deadline,
                        label: 'Deadline',
                        optional: true,
                        validator: (v) => _validateDate(v, isDeadline: true),
                      ),
                    ];
                    return box.maxWidth < 480
                        ? Column(
                            children: [
                              fields[0],
                              const SizedBox(height: 16),
                              fields[1],
                            ],
                          )
                        : Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: fields[0]),
                              const SizedBox(width: 16),
                              Expanded(child: fields[1]),
                            ],
                          );
                  },
                ),
                const SizedBox(height: 16),
                Text('Deadline cepat', style: AppTextStyles.caption),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final option in {
                      0: 'Hari ini',
                      1: 'Besok',
                      7: 'Minggu depan',
                    }.entries)
                      ActionChip(
                        label: Text(option.value),
                        onPressed: () {
                          final now = DateTime.now();
                          deadline.text = DateFormat('yyyy-MM-dd').format(
                            DateTime(now.year, now.month, now.day + option.key),
                          );
                        },
                      ),
                    ActionChip(
                      label: const Text('Tanpa deadline'),
                      onPressed: deadline.clear,
                    ),
                  ],
                ),
              ],
            ),
            AppSubmitButton(
              label: editing ? 'Simpan perubahan' : 'Tambahkan task',
              icon: editing ? Icons.check_rounded : Icons.add_rounded,
              onPressed: onSave,
            ),
            if (editing)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: TextButton.icon(
                  onPressed: onDelete,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.danger,
                  ),
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text('Hapus task'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
