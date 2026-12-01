import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/data_revision.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/repositories/category_catalog.dart';
import '../../../shared/widgets/api_feedback.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_submit_button.dart';
import '../providers/schedule_providers.dart';

class ScheduleFormScreen extends ConsumerStatefulWidget {
  const ScheduleFormScreen({super.key, this.entryId});
  final String? entryId;
  @override
  ConsumerState<ScheduleFormScreen> createState() => _ScheduleFormState();
}

class _ScheduleFormState extends ConsumerState<ScheduleFormScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  late DateTime _start, _end;
  DateTime? _reminder;
  String _categoryId = '', _taskId = '';
  List<Map<String, dynamic>> _tasks = [];
  bool _loading = true, _busy = false;
  Object? _error;
  bool get _editing => widget.entryId != null;

  @override
  void initState() {
    super.initState();
    final day = ref.read(selectedDayProvider);
    _start = DateTime(day.year, day.month, day.day, 9);
    _end = _start.add(const Duration(hours: 1));
    _load();
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = ref.read(apiClientProvider);
      final categories = await api.all('/categories');
      final tasks = await api.all('/tasks');
      final data = _editing
          ? await api.object('GET', '/schedules/${widget.entryId}')
          : null;
      if (!mounted) return;
      CategoryCatalog.load(categories);
      _tasks = tasks;
      if (data != null) {
        _title.text = data['title'] as String;
        _description.text = data['description'] as String? ?? '';
        _categoryId = data['category_id']?.toString() ?? '';
        _taskId = data['task_id']?.toString() ?? '';
        _start = DateTime.parse(data['start_datetime'] as String).toLocal();
        _end = DateTime.parse(data['end_datetime'] as String).toLocal();
        _reminder = data['reminder_at'] == null
            ? null
            : DateTime.parse(data['reminder_at'] as String).toLocal();
      }
      setState(() => _loading = false);
    } catch (error) {
      if (mounted)
        setState(() {
          _error = error;
          _loading = false;
        });
    }
  }

  Future<void> _pick(String target) async {
    final current = target == 'start'
        ? _start
        : target == 'end'
        ? _end
        : _reminder ?? _start;
    final date = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(current.year < 1900 ? current.year : 1900),
      lastDate: DateTime(current.year > 2100 ? current.year : 2100, 12, 31),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (time == null || !mounted) return;
    final value = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    setState(() {
      if (target == 'start') {
        final shift = value.difference(_start);
        _end = _end.add(shift);
        if (_reminder != null) _reminder = _reminder!.add(shift);
        _start = value;
      } else if (target == 'end') {
        _end = value;
      } else {
        _reminder = value;
      }
    });
  }

  void _refresh() {
    ref.invalidate(scheduleEntriesProvider);
    ref.read(dataRevisionProvider.notifier).state++;
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    if (!_end.isAfter(_start) || (_reminder?.isAfter(_start) ?? false)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Waktu selesai harus setelah mulai; pengingat tidak boleh setelah mulai.',
          ),
        ),
      );
      return;
    }
    setState(() => _busy = true);
    await apiAction(context, () async {
      String utc(DateTime date) =>
          DateFormat('yyyy-MM-dd HH:mm:ss').format(date.toUtc());
      await ref
          .read(apiClientProvider)
          .object(
            _editing ? 'PUT' : 'POST',
            '/schedules${_editing ? '/${widget.entryId}' : ''}',
            data: {
              'title': _title.text.trim(),
              'description': _description.text.trim().isEmpty
                  ? null
                  : _description.text.trim(),
              'category_id': int.tryParse(_categoryId),
              'task_id': int.tryParse(_taskId),
              'start_datetime': utc(_start),
              'end_datetime': utc(_end),
              'reminder_at': _reminder == null ? null : utc(_reminder!),
            },
          );
      _refresh();
      ref.read(selectedDayProvider.notifier).state = DateTime(
        _start.year,
        _start.month,
        _start.day,
      );
      ref.read(visibleMonthProvider.notifier).state = DateTime(
        _start.year,
        _start.month,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _editing
                ? 'Jadwal berhasil diperbarui.'
                : 'Jadwal berhasil ditambahkan.',
          ),
        ),
      );
      context.pop(true);
    });
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _delete() async {
    if (_busy) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Hapus jadwal ini?'),
        content: const Text('Penghapusan permanen dan tidak dapat dibatalkan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text(
              'Hapus',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    setState(() => _busy = true);
    await apiAction(context, () async {
      await ref
          .read(apiClientProvider)
          .request('DELETE', '/schedules/${widget.entryId}');
      _refresh();
      if (mounted) context.pop(true);
    });
    if (mounted) setState(() => _busy = false);
  }

  Widget _section(String title, String subtitle, List<Widget> children) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTextStyles.titleMedium),
              const SizedBox(height: 4),
              Text(subtitle, style: AppTextStyles.caption),
              const SizedBox(height: 20),
              ...children,
            ],
          ),
        ),
      );

  Widget _timeCard(String label, DateTime date, String target, IconData icon) =>
      AppCard(
        onTap: () => _pick(target),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: AppColors.primary),
                const SizedBox(width: 8),
                Text(label, style: AppTextStyles.caption),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              DateFormat('HH:mm').format(date),
              style: AppTextStyles.headlineSmall,
            ),
            const SizedBox(height: 4),
            Text(
              DateFormat('EEE, d MMM yyyy').format(date),
              style: AppTextStyles.caption,
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final category = CategoryCatalog.byId(_categoryId);
    final minutes = _end.difference(_start).inMinutes;
    final lead = _reminder == null ? null : _start.difference(_reminder!);
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text(_editing ? 'Edit Schedule' : 'New Schedule'),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? ApiFailure(error: _error, retry: _load)
            : AbsorbPointer(
                absorbing: _busy,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: Form(
                      key: _form,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                        children: [
                          ValueListenableBuilder<TextEditingValue>(
                            valueListenable: _title,
                            builder: (context, value, _) => Container(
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
                                children: [
                                  Icon(
                                    Icons.event_available_rounded,
                                    color: category.color,
                                    size: 32,
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          category.name,
                                          style: AppTextStyles.caption,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          value.text.trim().isEmpty
                                              ? 'Ruang untuk rencana barumu'
                                              : value.text.trim(),
                                          style: AppTextStyles.titleLarge,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          DateFormat('d MMM · HH:mm')
                                              .format(_start),
                                          style: AppTextStyles.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          _section(
                            'Detail aktivitas',
                            'Beri nama dan warna untuk rencanamu.',
                            [
                              TextFormField(
                                controller: _title,
                                maxLength: 255,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                decoration: const InputDecoration(
                                  labelText: 'Judul aktivitas',
                                  hintText: 'Apa yang ingin kamu rencanakan?',
                                  prefixIcon: Icon(Icons.event_outlined),
                                ),
                                validator: (v) => v == null || v.trim().isEmpty
                                    ? 'Judul wajib diisi.'
                                    : null,
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _description,
                                maxLines: 3,
                                maxLength: 10000,
                                decoration: const InputDecoration(
                                  labelText: 'Deskripsi / lokasi (opsional)',
                                  hintText:
                                      'Catatan, tempat, atau link pertemuan',
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Kategori & warna',
                                style: AppTextStyles.titleSmall,
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final item in CategoryCatalog.all)
                                    ChoiceChip(
                                      label: Text(item.name),
                                      selected: item.id == _categoryId,
                                      avatar: CircleAvatar(
                                        radius: 5,
                                        backgroundColor: item.color,
                                      ),
                                      selectedColor: item.color.withValues(
                                        alpha: 0.15,
                                      ),
                                      onSelected: (_) =>
                                          setState(() => _categoryId = item.id),
                                    ),
                                ],
                              ),
                            ],
                          ),
                          _section(
                            'Tanggal & waktu',
                            'Ketuk kartu untuk memilih tanggal dan jam.',
                            [
                              LayoutBuilder(
                                builder: (context, box) {
                                  final cards = [
                                    _timeCard(
                                      'Mulai',
                                      _start,
                                      'start',
                                      Icons.play_arrow_rounded,
                                    ),
                                    _timeCard(
                                      'Selesai',
                                      _end,
                                      'end',
                                      Icons.stop_rounded,
                                    ),
                                  ];
                                  return box.maxWidth < 350
                                      ? Column(
                                          children: [
                                            cards[0],
                                            const SizedBox(height: 12),
                                            cards[1],
                                          ],
                                        )
                                      : Row(
                                          children: [
                                            Expanded(child: cards[0]),
                                            const SizedBox(width: 12),
                                            Expanded(child: cards[1]),
                                          ],
                                        );
                                },
                              ),
                              const SizedBox(height: 14),
                              Text(
                                minutes <= 0
                                    ? 'Waktu selesai harus setelah mulai.'
                                    : 'Durasi ${minutes ~/ 60} jam ${minutes % 60} menit · waktu lokal',
                                style: AppTextStyles.caption.copyWith(
                                  color: minutes <= 0
                                      ? AppColors.danger
                                      : AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                children: [
                                  for (final m in [30, 60, 90, 120])
                                    ActionChip(
                                      label: Text('$m menit'),
                                      onPressed: () => setState(
                                        () => _end = _start.add(
                                          Duration(minutes: m),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                          _section(
                            'Pengingat',
                            'Simpan waktu pengingat. Notifikasi belum tersedia.',
                            [
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  ChoiceChip(
                                    label: const Text('Tidak ada'),
                                    selected: _reminder == null,
                                    onSelected: (_) =>
                                        setState(() => _reminder = null),
                                  ),
                                  for (final m in [5, 10, 15, 30, 60])
                                    ChoiceChip(
                                      label: Text('$m menit sebelum'),
                                      selected: lead == Duration(minutes: m),
                                      onSelected: (_) => setState(
                                        () => _reminder = _start.subtract(
                                          Duration(minutes: m),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              TextButton.icon(
                                onPressed: () => _pick('reminder'),
                                icon: const Icon(Icons.tune_rounded, size: 18),
                                label: const Text('Pilih waktu sendiri'),
                              ),
                              if (_reminder != null)
                                Text(
                                  DateFormat('d MMM yyyy, HH:mm')
                                      .format(_reminder!),
                                  style: AppTextStyles.caption,
                                ),
                            ],
                          ),
                          _section(
                            'Hubungkan task',
                            'Opsional, agar aktivitas dan pekerjaanmu terhubung.',
                            [
                              DropdownButtonFormField<String>(
                                initialValue: _taskId,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Task terkait',
                                  prefixIcon: Icon(Icons.link_rounded),
                                ),
                                items: [
                                  const DropdownMenuItem(
                                    value: '',
                                    child: Text('Tidak terhubung'),
                                  ),
                                  if (_taskId.isNotEmpty &&
                                      !_tasks.any(
                                        (t) => t['id'].toString() == _taskId,
                                      ))
                                    DropdownMenuItem(
                                      value: _taskId,
                                      child: const Text('Task sebelumnya'),
                                    ),
                                  for (final task in _tasks)
                                    DropdownMenuItem(
                                      value: task['id'].toString(),
                                      child: Text(
                                        task['title'].toString(),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                ],
                                onChanged: (value) =>
                                    setState(() => _taskId = value ?? ''),
                              ),
                            ],
                          ),
                          AppSubmitButton(
                            label: _editing
                                ? 'Simpan perubahan'
                                : 'Tambahkan jadwal',
                            icon: _editing
                                ? Icons.check_rounded
                                : Icons.add_rounded,
                            onPressed: _save,
                          ),
                          if (_editing)
                            Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: TextButton.icon(
                                onPressed: _delete,
                                style: TextButton.styleFrom(
                                  foregroundColor: AppColors.danger,
                                ),
                                icon: const Icon(Icons.delete_outline_rounded),
                                label: const Text('Hapus jadwal'),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
