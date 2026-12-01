import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/data_revision.dart';
import '../../../shared/widgets/api_feedback.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/app_badge.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_submit_button.dart';
import '../../../shared/widgets/app_text_form_field.dart';
import '../../../shared/widgets/app_date_time_field.dart';
import '../../../shared/widgets/empty_state.dart';
import '../widgets/planner_widgets.dart';
import '../../auth/providers/auth_provider.dart';
import '../../schedule/providers/schedule_providers.dart';

final aiPlansProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((
  ref,
) {
  final user = ref.watch(authProvider);
  if (user == null) return Future.value([]);
  return ref.watch(apiClientProvider).all('/ai/plans');
});

final aiPlanProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String>((ref, id) {
      ref.watch(authProvider);
      return ref.watch(apiClientProvider).object('GET', '/ai/plans/$id');
    });

class AiPlannerScreen extends ConsumerWidget {
  const AiPlannerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plans = ref.watch(aiPlansProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('AI Smart Planner')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/ai-planner/new'),
        icon: const Icon(Icons.auto_awesome),
        label: const Text('Buat rencana'),
      ),
      body: plans.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ApiFailure(
          error: error,
          retry: () => ref.invalidate(aiPlansProvider),
        ),
        data: (rows) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(aiPlansProvider);
            await ref.read(aiPlansProvider.future);
          },
          child: PlannerContent(
            children: [
              const PlannerHero(
                title: 'Rencanakan hari lebih mudah.',
                subtitle: 'Ceritakan aktivitasmu. AI membantu menyusun jadwal, kamu yang menentukan hasil akhirnya.',
              ),
              const SizedBox(height: AppSpacing.xxl),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Rencana kamu',
                      style: AppTextStyles.titleLarge,
                    ),
                  ),
                  AppBadge(label: '${rows.length} rencana'),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              if (rows.isEmpty)
                const AppCard(
                  child: EmptyState(
                    icon: Icons.auto_awesome_rounded,
                    title: 'Mulai dari rencana pertama',
                    message: 'Tambahkan aktivitas dan waktu luangmu untuk membuat draft jadwal.',
                  ),
                ),
              for (final plan in rows)
                AppCard(
                  margin: const EdgeInsets.only(bottom: AppSpacing.md),
                  onTap: () => context.push('/ai-planner/${plan['id']}'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          PlannerStatus(status: plan['status'] as String),
                          const Spacer(),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.textSecondary,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        plan['title'] as String,
                        style: AppTextStyles.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        '${plan['start_date']} - ${plan['end_date']}',
                        style: AppTextStyles.caption,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppBadge(
                        label: '${plan['items_count']} aktivitas',
                        leading: Icons.event_note_outlined,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class AiPlanGenerateScreen extends ConsumerStatefulWidget {
  const AiPlanGenerateScreen({super.key});
  @override
  ConsumerState<AiPlanGenerateScreen> createState() => _AiPlanGenerateState();
}

class _AiPlanGenerateState extends ConsumerState<AiPlanGenerateScreen> {
  final _form = GlobalKey<FormState>();
  final _fields = <String, TextEditingController>{};
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final today = DateTime.now();
    for (final entry in {
      'prompt': '',
      'start_date': DateFormat('yyyy-MM-dd').format(today),
      'end_date': DateFormat('yyyy-MM-dd')
          .format(today.add(const Duration(days: 6))),
      'timezone': 'Asia/Jakarta',
      'day_start': '07:00',
      'day_end': '22:00',
      'break_minutes': '15',
      'default_duration_minutes': '60',
      'notes': '',
    }.entries) {
      _fields[entry.key] = TextEditingController(text: entry.value);
    }
  }

  @override
  void dispose() {
    for (final field in _fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  String value(String name) => _fields[name]!.text.trim();

  Future<void> _generate() async {
    if (!_form.currentState!.validate() || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final plan = await ref
          .read(apiClientProvider)
          .object(
            'POST',
            '/ai/plans/generate',
            data: {
              'prompt': value('prompt'),
              'start_date': value('start_date'),
              'end_date': value('end_date'),
              'timezone': value('timezone'),
              'preferences': {
                'day_start': value('day_start'),
                'day_end': value('day_end'),
                'break_minutes': int.parse(value('break_minutes')),
                'default_duration_minutes': int.parse(
                  value('default_duration_minutes'),
                ),
                'notes': value('notes'),
              },
            },
          );
      if (!mounted) return;
      ref.invalidate(aiPlansProvider);
      context.replace('/ai-planner/${plan['id']}');
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget field(
    String key,
    String label, {
    int lines = 1,
    bool number = false,
    bool optional = false,
    String? hint,
    IconData? icon,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.lg),
    child: ['start_date', 'end_date', 'day_start', 'day_end'].contains(key)
        ? AppDateTimeField(
            controller: _fields[key]!,
            label: label,
            mode: key.startsWith('day_')
                ? DateTimeFieldMode.time
                : DateTimeFieldMode.date,
          )
        : AppTextFormField(
            label: label,
            controller: _fields[key],
            hint: hint,
            prefixIcon: icon,
            maxLines: lines,
            keyboardType: number ? TextInputType.number : TextInputType.text,
            validator: (text) {
              if (!optional && (text == null || text.trim().isEmpty))
                return 'Wajib diisi';
              if (number && int.tryParse(text ?? '') == null)
                return 'Masukkan bilangan bulat';
              return null;
            },
          ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Buat rencana')),
    body: SafeArea(
      child: Form(
        key: _form,
        child: AbsorbPointer(
          absorbing: _busy,
          child: PlannerContent(
            children: [
              const PlannerHero(
                title: 'Apa rencanamu?',
                subtitle: 'Atur aktivitas, waktu luang, dan jeda istirahat. Hasilnya bisa kamu tinjau sebelum disimpan.',
              ),
              const SizedBox(height: AppSpacing.xxl),
              PlannerSection(
                title: 'Aktivitasmu',
                icon: Icons.edit_note_rounded,
                subtitle:
                    'Sebutkan kegiatan, frekuensi, durasi, dan prioritasnya.',
                children: [
                  field(
                    'prompt',
                    'Ceritakan rencanamu',
                    lines: 5,
                    hint: 'Contoh: Belajar pemrograman 2 jam setiap hari, olahraga 3 kali seminggu, dan mengerjakan proyek pada malam hari.',
                  ),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final example in [
                        'Belajar & proyek',
                        'Kerja & olahraga',
                        'Rutinitas harian',
                      ])
                        ActionChip(
                          avatar: const Icon(
                            Icons.add_rounded,
                            size: 16,
                            color: AppColors.primary,
                          ),
                          label: Text(example),
                          onPressed: () {
                            _fields['prompt']!.text = switch (example) {
                              'Belajar & proyek' => 'Belajar pemrograman 2 jam setiap hari dan mengerjakan proyek prioritas tinggi selama 1 jam pada malam hari.',
                              'Kerja & olahraga' => 'Kerja fokus 2 jam setiap pagi dan olahraga 30 menit sebanyak tiga kali seminggu.',
                              _ => 'Membaca 30 menit setiap pagi, merapikan rumah 30 menit sore hari, dan menulis jurnal 15 menit sebelum tidur.',
                            };
                          },
                        ),
                    ],
                  ),
                ],
              ),
              PlannerSection(
                title: 'Rentang jadwal',
                icon: Icons.calendar_month_outlined,
                subtitle: 'Maksimal 14 hari dalam satu rencana.',
                children: [
                  field(
                    'start_date',
                    'Tanggal mulai',
                    hint: 'YYYY-MM-DD',
                    icon: Icons.event_outlined,
                  ),
                  field(
                    'end_date',
                    'Tanggal selesai',
                    hint: 'YYYY-MM-DD',
                    icon: Icons.event_available_outlined,
                  ),
                  field(
                    'timezone',
                    'Zona waktu',
                    hint: 'Asia/Jakarta',
                    icon: Icons.public_rounded,
                  ),
                ],
              ),
              PlannerSection(
                title: 'Waktu & ritme',
                icon: Icons.schedule_rounded,
                subtitle: 'Sisakan ruang untuk istirahat di antara aktivitas.',
                children: [
                  field(
                    'day_start',
                    'Jam aktif mulai',
                    hint: '07:00',
                    icon: Icons.wb_sunny_outlined,
                  ),
                  field(
                    'day_end',
                    'Jam aktif selesai',
                    hint: '22:00',
                    icon: Icons.bedtime_outlined,
                  ),
                  field(
                    'break_minutes',
                    'Jeda antaraktivitas (menit)',
                    number: true,
                    icon: Icons.coffee_outlined,
                  ),
                  field(
                    'default_duration_minutes',
                    'Durasi default (menit)',
                    number: true,
                    icon: Icons.timelapse_rounded,
                  ),
                  field(
                    'notes',
                    'Preferensi tambahan (opsional)',
                    lines: 3,
                    optional: true,
                    hint: 'Contoh: Hindari kegiatan berat pada sore hari.',
                  ),
                ],
              ),
              const PlannerNotice(
                text: 'Instruksi dan waktu jadwal terisi dikirim ke Groq untuk menyusun rekomendasi. Hindari informasi rahasia. Jadwal belum aktif sampai kamu menyetujuinya.',
              ),
              if (_error != null) PlannerNotice(text: _error!, error: true),
              if (_busy)
                const Padding(
                  padding: EdgeInsets.only(bottom: AppSpacing.lg),
                  child: LinearProgressIndicator(),
                ),
              AppSubmitButton(
                label: 'Buat draft jadwal',
                icon: Icons.auto_awesome_rounded,
                onPressed: _busy ? null : _generate,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class AiPlanDetailScreen extends ConsumerStatefulWidget {
  const AiPlanDetailScreen({super.key, required this.id});
  final String id;
  @override
  ConsumerState<AiPlanDetailScreen> createState() => _AiPlanDetailState();
}

class _AiPlanDetailState extends ConsumerState<AiPlanDetailScreen> {
  bool _busy = false;
  String? _error;

  Future<bool> _confirm(String title, String text) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(text),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Ya, lanjutkan'),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _mutate(
    String method,
    String suffix, {
    Map<String, dynamic>? data,
    bool close = false,
  }) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(apiClientProvider)
          .request(method, '/ai/plans/${widget.id}$suffix', data: data);
      if (!mounted) return;
      ref.invalidate(aiPlansProvider);
      ref.invalidate(aiPlanProvider(widget.id));
      if (suffix == '/approve') {
        ref.invalidate(scheduleEntriesProvider);
        ref.read(dataRevisionProvider.notifier).state++;
      }
      if (close) context.pop();
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _edit(Map<String, dynamic> item) async {
    final data = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _EditPlanItemDialog(item: item),
    );
    if (data != null && mounted)
      await _mutate('PUT', '/items/${item['id']}', data: data);
  }

  String displayTime(dynamic value) =>
      DateFormat('dd MMM yyyy HH:mm')
          .format(DateTime.parse(value as String).toLocal());

  @override
  Widget build(BuildContext context) {
    final result = ref.watch(aiPlanProvider(widget.id));
    return Scaffold(
      appBar: AppBar(title: const Text('Tinjau rencana AI')),
      body: result.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ApiFailure(
          error: error,
          retry: () => ref.invalidate(aiPlanProvider(widget.id)),
        ),
        data: (plan) {
          final items = (plan['items'] as List).cast<Map<String, dynamic>>();
          final draft = plan['status'] == 'draft';
          return AbsorbPointer(
            absorbing: _busy,
            child: PlannerContent(
              children: [
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.xxl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PlannerStatus(status: plan['status'] as String),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        plan['title'] as String,
                        style: AppTextStyles.headlineMedium,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        '${plan['start_date']} - ${plan['end_date']}',
                        style: AppTextStyles.bodyMedium,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          AppBadge(
                            label: '${items.length} aktivitas',
                            tone: AppBadgeTone.primary,
                            leading: Icons.event_note_outlined,
                          ),
                          AppBadge(
                            label: plan['timezone'] as String,
                            leading: Icons.public_rounded,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      const Divider(),
                      const SizedBox(height: AppSpacing.lg),
                      Text('Instruksi kamu', style: AppTextStyles.titleSmall),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        plan['prompt'] as String,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                PlannerNotice(
                  text: draft
                      ? 'Periksa aktivitas dan waktunya sebelum menyetujui. Tanggal dan jam mengikuti zona waktu perangkat.'
                      : 'Rencana sudah disetujui. Kamu dapat mengelola jadwal aktif melalui halaman Schedule.',
                ),
                if (_busy) const LinearProgressIndicator(),
                if (_error != null) PlannerNotice(text: _error!, error: true),
                Text('Susunan aktivitas', style: AppTextStyles.titleLarge),
                const SizedBox(height: AppSpacing.lg),
                if (items.isEmpty)
                  const AppCard(
                    child: EmptyState(
                      icon: Icons.event_busy_outlined,
                      title: 'Belum ada aktivitas',
                      message: 'Draft kosong belum dapat disetujui. Buat rencana baru untuk menyusun aktivitas.',
                    ),
                  ),
                for (final item in items)
                  AppCard(
                    margin: const EdgeInsets.only(bottom: AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: [
                            AppBadge(
                              label: item['activity_type'] as String,
                              tone: AppBadgeTone.primary,
                            ),
                            AppBadge(
                              label: switch (item['priority']) {
                                'high' => 'Prioritas tinggi',
                                'low' => 'Prioritas rendah',
                                _ => 'Prioritas sedang',
                              },
                              tone: switch (item['priority']) {
                                'high' => AppBadgeTone.danger,
                                'low' => AppBadgeTone.success,
                                _ => AppBadgeTone.warning,
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          item['title'] as String,
                          style: AppTextStyles.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.schedule_rounded,
                              size: 18,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                '${displayTime(item['start_datetime'])}\n${displayTime(item['end_datetime'])}',
                                style: AppTextStyles.caption,
                              ),
                            ),
                          ],
                        ),
                        if (item['description'] != null) ...[
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            item['description'] as String,
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                        if (draft) ...[
                          const SizedBox(height: AppSpacing.md),
                          const Divider(),
                          const SizedBox(height: AppSpacing.xs),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton.icon(
                                onPressed: () => _edit(item),
                                icon: const Icon(Icons.edit_outlined, size: 18),
                                label: const Text('Edit'),
                              ),
                              TextButton.icon(
                                style: TextButton.styleFrom(
                                  foregroundColor: AppColors.danger,
                                ),
                                onPressed: () async {
                                  if (await _confirm(
                                        'Hapus aktivitas?',
                                        'Aktivitas ini akan dihapus dari draft.',
                                      ) &&
                                      mounted) {
                                    await _mutate(
                                      'DELETE',
                                      '/items/${item['id']}',
                                    );
                                  }
                                },
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 18,
                                ),
                                label: const Text('Hapus'),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                const SizedBox(height: AppSpacing.sm),
                if (draft)
                  AppSubmitButton(
                    label: 'Setujui & simpan jadwal',
                    icon: Icons.check_circle_outline,
                    onPressed: items.isEmpty || _busy
                        ? null
                        : () async {
                            if (await _confirm(
                                  'Setujui rencana?',
                                  '${items.length} aktivitas akan disimpan ke jadwal aktif setelah validasi ulang.',
                                ) &&
                                mounted) {
                              await _mutate('POST', '/approve');
                            }
                          },
                  ),
                const SizedBox(height: AppSpacing.md),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                  ),
                  onPressed: () async {
                    if (await _confirm(
                          'Hapus rencana?',
                          'Riwayat rencana dihapus. Jadwal yang sudah disetujui tidak ikut dihapus.',
                        ) &&
                        mounted) {
                      await _mutate('DELETE', '', close: true);
                    }
                  },
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: const Text('Hapus rencana'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _EditPlanItemDialog extends StatefulWidget {
  const _EditPlanItemDialog({required this.item});
  final Map<String, dynamic> item;
  @override
  State<_EditPlanItemDialog> createState() => _EditPlanItemDialogState();
}

class _EditPlanItemDialogState extends State<_EditPlanItemDialog> {
  final _form = GlobalKey<FormState>();
  final _fields = <String, TextEditingController>{};
  late String _priority;
  @override
  void initState() {
    super.initState();
    _priority = widget.item['priority'] as String;
    for (final key in [
      'title',
      'description',
      'activity_type',
      'start_datetime',
      'end_datetime',
    ]) {
      var value = widget.item[key]?.toString() ?? '';
      if (key.endsWith('_datetime'))
        value = DateFormat('yyyy-MM-dd HH:mm:ss')
            .format(DateTime.parse(value).toLocal());
      _fields[key] = TextEditingController(text: value);
    }
  }

  @override
  void dispose() {
    for (final field in _fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Edit aktivitas draft'),
    content: SizedBox(
      width: 480,
      child: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const PlannerNotice(
                text: 'Pilih tanggal, lalu jam. Waktu mengikuti zona waktu perangkat dan dikonversi otomatis saat disimpan.',
              ),
              for (final entry in _fields.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                  child: entry.key.endsWith('_datetime')
                      ? AppDateTimeField(
                          controller: entry.value,
                          label: entry.key == 'start_datetime'
                              ? 'Waktu mulai'
                              : 'Waktu selesai',
                          mode: DateTimeFieldMode.dateTime,
                        )
                      : AppTextFormField(
                          controller: entry.value,
                          label: switch (entry.key) {
                            'title' => 'Nama aktivitas',
                            'description' => 'Deskripsi (opsional)',
                            'activity_type' => 'Jenis aktivitas',
                            'start_datetime' => 'Waktu mulai',
                            _ => 'Waktu selesai',
                          },
                          maxLines: entry.key == 'description' ? 3 : 1,
                          validator: (value) =>
                              entry.key != 'description' &&
                                  (value == null || value.trim().isEmpty)
                              ? 'Wajib diisi'
                              : null,
                        ),
                ),
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(labelText: 'Prioritas'),
                initialValue: _priority,
                items: ['low', 'medium', 'high']
                    .map(
                      (p) => DropdownMenuItem(
                        value: p,
                        child: Text(switch (p) {
                          'high' => 'Tinggi',
                          'low' => 'Rendah',
                          _ => 'Sedang',
                        }),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) _priority = value;
                },
              ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      ElevatedButton(
        onPressed: () {
          if (!_form.currentState!.validate()) return;
          Navigator.pop(context, <String, dynamic>{
            for (final entry in _fields.entries)
              entry.key:
                  entry.key == 'description' && entry.value.text.trim().isEmpty
                  ? null
                  : entry.key.endsWith('_datetime')
                  ? DateFormat('yyyy-MM-dd HH:mm:ss').format(
                      DateFormat('yyyy-MM-dd HH:mm:ss')
                          .parseStrict(entry.value.text)
                          .toUtc(),
                    )
                  : entry.value.text.trim(),
            'priority': _priority,
          });
        },
        child: const Text('Simpan perubahan'),
      ),
    ],
  );
}
