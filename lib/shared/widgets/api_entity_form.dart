import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/network/api_client.dart';
import '../../core/network/data_revision.dart';
import '../../data/repositories/category_catalog.dart';
import '../../features/tasks/providers/tasks_providers.dart';
import '../../features/tasks/widgets/task_form_content.dart';
import '../../features/notes/providers/notes_providers.dart';
import '../../features/schedule/providers/schedule_providers.dart';
import '../../features/habits/providers/habits_providers.dart';
import '../../features/notes/models/note.dart';
import '../../features/notes/widgets/note_color_picker.dart';
import '../../core/theme/app_colors.dart';
import 'api_feedback.dart';
import 'app_submit_button.dart';
import 'app_date_time_field.dart';

/// Forms use the actual Laravel contract; no unsupported fields are discarded.
class ApiEntityForm extends ConsumerStatefulWidget {
  const ApiEntityForm({
    super.key,
    required this.entity,
    this.id,
    this.initialTaskDeadline,
  });
  final String entity;
  final String? id;
  final String? initialTaskDeadline;
  @override
  ConsumerState<ApiEntityForm> createState() => _ApiEntityFormState();
}

class _ApiEntityFormState extends ConsumerState<ApiEntityForm> {
  final _form = GlobalKey<FormState>();
  final _text = <String, TextEditingController>{};
  Map<String, dynamic> _values = {};
  List<Map<String, dynamic>> _related = [];
  bool _loading = true;
  bool _busy = false;
  Object? _error;
  String get _entity => widget.entity;
  String get _label => switch (_entity) {
    'tasks' => 'Task',
    'notes' => 'Catatan',
    'schedules' => 'Jadwal',
    _ => 'Habit',
  };
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in _text.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = ref.read(apiClientProvider);
      final values = widget.id == null
          ? <String, dynamic>{
              'priority': 'medium',
              'status': 'pending',
              'is_pinned': false,
              'frequency': 'daily',
              if (_entity == 'tasks' && widget.initialTaskDeadline != null)
                'deadline': widget.initialTaskDeadline,
              'target_per_week': 7,
            }
          : await api.object('GET', '/$_entity/${widget.id}');
      final related = _entity == 'tasks'
          ? await api.all('/categories')
          : (_entity == 'notes' || _entity == 'schedules')
          ? await api.all('/tasks')
          : <Map<String, dynamic>>[];
      final categories = _entity == 'schedules'
          ? await api.all('/categories')
          : null;
      if (!mounted) return;
      _values = values;
      _related = related;
      if (_entity == 'tasks') CategoryCatalog.load(related);
      if (categories != null) CategoryCatalog.load(categories);
      for (final key in [
        'title',
        'name',
        'description',
        'content',
        'start_date',
        'deadline',
        'start_datetime',
        'end_datetime',
        'reminder_at',
        'target_per_week',
      ]) {
        var value = values[key]?.toString() ?? '';
        if (key.endsWith('_datetime') || key == 'reminder_at') {
          if (value.isNotEmpty) {
            value = DateFormat('yyyy-MM-dd HH:mm:ss')
                .format(DateTime.parse(value).toLocal());
          }
        }
        (_text[key] ??= TextEditingController()).text = value;
      }
      setState(() => _loading = false);
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error;
          _loading = false;
        });
      }
    }
  }

  String? _optional(String key) {
    final value = _text[key]!.text.trim();
    return value.isEmpty ? null : value;
  }

  String? _utc(String key) {
    final value = _optional(key);
    if (value == null) return null;
    return DateFormat('yyyy-MM-dd HH:mm:ss')
        .format(DateFormat('yyyy-MM-dd HH:mm:ss').parseStrict(value).toUtc());
  }

  Map<String, dynamic> _body() => switch (_entity) {
    'tasks' => {
      'title': _text['title']!.text.trim(),
      'description': _optional('description'),
      'category_id': _values['category_id'],
      'start_date': _optional('start_date'),
      'deadline': _optional('deadline'),
      'priority': _values['priority'],
      'status': _values['status'],
    },
    'notes' => {
      'title': _text['title']!.text.trim(),
      'content': _text['content']!.text.trim(),
      'color': NoteColor.fromKey(_values['color'] as String?).storageKey,
      'task_id': _values['task_id'],
      'is_pinned': _values['is_pinned'] ?? false,
    },
    'schedules' => {
      'category_id': _values['category_id'],
      'title': _text['title']!.text.trim(),
      'description': _optional('description'),
      'task_id': _values['task_id'],
      'start_datetime': _utc('start_datetime'),
      'end_datetime': _utc('end_datetime'),
      'reminder_at': _utc('reminder_at'),
    },
    _ => {
      'name': _text['name']!.text.trim(),
      'description': _optional('description'),
      'frequency': _values['frequency'],
      'target_per_week': _values['frequency'] == 'daily'
          ? 7
          : int.parse(_text['target_per_week']!.text),
    },
  };

  void _refresh() {
    ref.invalidate(tasksProvider);
    ref.invalidate(notesProvider);
    ref.invalidate(scheduleEntriesProvider);
    ref.invalidate(habitsProvider);
    ref.read(dataRevisionProvider.notifier).state++;
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() => _busy = true);
    await apiAction(context, () async {
      await ref
          .read(apiClientProvider)
          .object(
            widget.id == null ? 'POST' : 'PUT',
            '/$_entity${widget.id == null ? '' : '/${widget.id}'}',
            data: _body(),
          );
      _refresh();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$_label tersimpan.')));
        context.pop(true);
      }
    });
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _delete() async {
    if (_busy) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Hapus $_label?'),
        content: const Text('Penghapusan permanen dan tidak dapat dibatalkan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    setState(() => _busy = true);
    await apiAction(context, () async {
      await ref
          .read(apiClientProvider)
          .request('DELETE', '/$_entity/${widget.id}');
      _refresh();
      if (mounted) context.pop();
    });
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _suggest() async {
    if (_busy) return;
    setState(() => _busy = true);
    await apiAction(context, () async {
      final result = await ref
          .read(apiClientProvider)
          .object(
            'POST',
            '/tasks/suggest-category',
            data: {'description': _text['description']!.text.trim()},
          );
      final category = result['suggested_category'] as Map;
      if (!_related.any((e) => e['id'] == category['id'])) {
        throw const ApiException(
          'Kategori berubah. Buka kembali form untuk memuat kategori.',
        );
      }
      if (mounted) setState(() => _values['category_id'] = category['id']);
    });
    if (mounted) setState(() => _busy = false);
  }

  Widget _field(
    String key,
    String label, {
    bool required = false,
    int lines = 1,
    bool date = false,
    bool time = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: date || time
        ? AppDateTimeField(
            controller: _text[key]!,
            label: label,
            mode: time ? DateTimeFieldMode.dateTime : DateTimeFieldMode.date,
            optional: !required,
          )
        : TextFormField(
            controller: _text[key],
            maxLines: lines,
            decoration: InputDecoration(
              labelText: label,
              hintText: time
                  ? '2026-11-25 09:00:00'
                  : date
                  ? '2026-11-25'
                  : null,
            ),
            validator: (value) {
              final v = value?.trim() ?? '';
              if (v.isEmpty) return required ? '$label wajib diisi' : null;
              if (date || time) {
                try {
                  DateFormat(time ? 'yyyy-MM-dd HH:mm:ss' : 'yyyy-MM-dd')
                      .parseStrict(v);
                } catch (_) {
                  return time
                      ? 'Gunakan YYYY-MM-DD HH:mm:ss'
                      : 'Gunakan YYYY-MM-DD';
                }
              }
              if (key == 'target_per_week') {
                final n = int.tryParse(v);
                if (n == null || n < 1 || n > 7) return 'Target harus 1–7';
              }
              return null;
            },
          ),
  );
  Widget _choice(String key, String label, List<String> options) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: DropdownButtonFormField<String>(
      initialValue: _values[key] as String?,
      decoration: InputDecoration(labelText: label),
      items: options
          .map((s) => DropdownMenuItem(value: s, child: Text(s)))
          .toList(),
      onChanged: (s) => setState(() => _values[key] = s),
    ),
  );
  Widget _categoryPicker() => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Kategori & warna'),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final category in CategoryCatalog.all)
              ChoiceChip(
                label: Text(category.name),
                avatar: CircleAvatar(
                  radius: 5,
                  backgroundColor: category.color,
                ),
                selected:
                    (_values['category_id']?.toString() ?? '') == category.id,
                selectedColor: category.color.withValues(alpha: 0.15),
                labelStyle: TextStyle(color: AppColors.textPrimary),
                onSelected: (_) => setState(
                  () => _values['category_id'] = int.tryParse(category.id),
                ),
              ),
          ],
        ),
      ],
    ),
  );

  Widget _relation(String key, String label) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: DropdownButtonFormField<String>(
      key: ValueKey('$key-${_values[key]}'),
      initialValue: _values[key]?.toString() ?? '',
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        const DropdownMenuItem(value: '', child: Text('Tidak terhubung')),
        ..._related.map(
          (e) => DropdownMenuItem(
            value: e['id'].toString(),
            child: Text(
              (e['name'] ?? e['title']).toString(),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
      onChanged: (s) => setState(() => _values[key] = int.tryParse(s ?? '')),
    ),
  );
  @override
  Widget build(BuildContext context) {
    if (_entity == 'tasks') {
      return PopScope(
        canPop: !_busy,
        child: Scaffold(
          appBar: AppBar(
            title: Text(widget.id == null ? 'New Task' : 'Edit Task'),
          ),
          body: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? ApiFailure(error: _error, retry: _load)
              : AbsorbPointer(
                  absorbing: _busy,
                  child: Form(
                    key: _form,
                    child: TaskFormContent(
                      title: _text['title']!,
                      description: _text['description']!,
                      start: _text['start_date']!,
                      deadline: _text['deadline']!,
                      categoryId: _values['category_id']?.toString() ?? '',
                      priority: _values['priority'] as String? ?? 'medium',
                      status: _values['status'] as String? ?? 'pending',
                      editing: widget.id != null,
                      onCategory: (id) => setState(
                        () => _values['category_id'] = int.tryParse(id),
                      ),
                      onPriority: (value) =>
                          setState(() => _values['priority'] = value),
                      onStatus: (value) =>
                          setState(() => _values['status'] = value),
                      onSave: _save,
                      onDelete: _delete,
                      onSuggest:
                          const bool.fromEnvironment(
                            'ENABLE_AI',
                            defaultValue: false,
                          )
                          ? _suggest
                          : null,
                    ),
                  ),
                ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: _entity == 'notes'
          ? NoteColor.fromKey(_values['color'] as String?).background
          : null,
      appBar: AppBar(
        title: Text('${widget.id == null ? 'Tambah' : 'Edit'} $_label'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? ApiFailure(error: _error, retry: _load)
          : AbsorbPointer(
              absorbing: _busy,
              child: Form(
                key: _form,
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    if (_entity == 'habits')
                      _field('name', 'Nama habit', required: true)
                    else
                      _field('title', 'Judul', required: true),
                    if (_entity == 'notes')
                      _field('content', 'Isi catatan', required: true, lines: 6)
                    else
                      _field('description', 'Deskripsi (opsional)', lines: 3),
                    if (_entity == 'tasks') ...[
                      _categoryPicker(),
                      if (const bool.fromEnvironment(
                        'ENABLE_AI',
                        defaultValue: false,
                      ))
                        TextButton.icon(
                          onPressed: _suggest,
                          icon: const Icon(Icons.auto_awesome),
                          label: const Text('Sarankan kategori'),
                        ),
                      _choice('priority', 'Prioritas', [
                        'low',
                        'medium',
                        'high',
                      ]),
                      _choice('status', 'Status', [
                        'pending',
                        'in_progress',
                        'completed',
                      ]),
                      _field(
                        'start_date',
                        'Tanggal mulai (opsional)',
                        date: true,
                      ),
                      _field('deadline', 'Deadline (opsional)', date: true),
                    ],
                    if (_entity == 'notes' || _entity == 'schedules')
                      _relation('task_id', 'Task terkait (opsional)'),
                    if (_entity == 'notes')
                      Padding(
                        padding: const EdgeInsets.only(bottom: 18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Warna catatan'),
                            const SizedBox(height: 12),
                            NoteColorPicker(
                              selected: NoteColor.fromKey(
                                _values['color'] as String?,
                              ),
                              onSelect: (color) => setState(
                                () => _values['color'] = color.storageKey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (_entity == 'notes')
                      SwitchListTile(
                        title: const Text('Pin catatan'),
                        value: _values['is_pinned'] == true,
                        onChanged: (v) =>
                            setState(() => _values['is_pinned'] = v),
                      ),
                    if (_entity == 'schedules') ...[
                      _categoryPicker(),
                      const Padding(
                        padding: EdgeInsets.only(bottom: 18),
                        child: Text(
                          'Pilih tanggal dan jam sesuai waktu lokal perangkat. Reminder menyimpan waktu pengingat; notifikasi belum tersedia.',
                        ),
                      ),
                      _field(
                        'start_datetime',
                        'Mulai',
                        required: true,
                        time: true,
                      ),
                      _field(
                        'end_datetime',
                        'Selesai',
                        required: true,
                        time: true,
                      ),
                      _field('reminder_at', 'Pengingat (opsional)', time: true),
                    ],
                    if (_entity == 'habits') ...[
                      _choice('frequency', 'Frekuensi', ['daily', 'weekly']),
                      if (_values['frequency'] == 'weekly')
                        _field(
                          'target_per_week',
                          'Target hari per minggu',
                          required: true,
                        )
                      else
                        const Padding(
                          padding: EdgeInsets.only(bottom: 18),
                          child: Text(
                            'Target harian: 7 hari per minggu. Check-in mengikuti tanggal UTC.',
                          ),
                        ),
                    ],
                    AppSubmitButton(
                      label: _busy ? 'Memproses…' : 'Simpan',
                      onPressed: _save,
                    ),
                    if (widget.id != null)
                      TextButton(
                        onPressed: _delete,
                        child: const Text('Hapus permanen'),
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}
