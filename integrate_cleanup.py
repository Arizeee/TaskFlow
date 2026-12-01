from pathlib import Path
import re
r=Path('lib')
p=r/'features/dashboard/screens/dashboard_screen.dart';s=p.read_text().replace('await ref.refresh(dashboardApiProvider.future);', 'ref.invalidate(dashboardApiProvider); await ref.read(dashboardApiProvider.future);');p.write_text(s)
p=r/'features/schedule/providers/schedule_providers.dart';s=p.read_text().replace('  final _busy = <String>{};\n','');p.write_text(s)
for p in r.rglob('*_screen.dart'):
 s=p.read_text()
 s=re.sub(r'(    if \(\w+Async.hasError\)) return Scaffold\(body: ApiFailure\(\n(      error: .*?)\)\);', r'\1 {\n      return Scaffold(body: ApiFailure(\n\2));\n    }', s)
 s=re.sub(r'onTogglePin: \(id\) => ref\s*\.read\(notesProvider.notifier\)\s*\.togglePin\(id\)', 'onTogglePin: (id) => apiAction(context, () => ref.read(notesProvider.notifier).togglePin(id))', s)
 s=re.sub(r'onToggle: \(\) => ref\s*\.read\(tasksProvider.notifier\)\s*\.toggle\(dayTasks\[i\].id\)', 'onToggle: () => apiAction(context, () => ref.read(tasksProvider.notifier).toggle(dayTasks[i].id))', s)
 if 'onToggleTask: (id) => tasksNotifier.toggle(id)' in s:
  s="import '../../../shared/widgets/api_feedback.dart';\n"+s
  s=s.replace('onToggleTask: (id) => tasksNotifier.toggle(id)', 'onToggleTask: (id) => apiAction(context, () => tasksNotifier.toggle(id))')
 p.write_text(s)
# Retain cross-midnight schedules in the calendar rather than losing the end date.
p=r/'features/schedule/models/schedule_entry.dart';s=p.read_text()
s=s.replace('required this.createdAt,','required this.createdAt,\n    this.endsAt,')
s=s.replace('final String id;', 'final String id;\n  final DateTime? endsAt;')
s=s.replace('    final a = dayOf(day);\n    final b = dayOf(target);', '''    if (endsAt != null) {
      final parts = startTime.split(':');
      final start = DateTime(day.year, day.month, day.day, int.parse(parts[0]), int.parse(parts[1]));
      final lower = dayOf(target);
      return start.isBefore(DateTime(lower.year, lower.month, lower.day + 1)) && endsAt!.isAfter(lower);
    }
    final a = dayOf(day);
    final b = dayOf(target);''')
s=s.replace('    final a = dayOf(day);\n    final m = dayOf(monthAnchor);', '''    if (endsAt != null) {
      final lower = DateTime(monthAnchor.year, monthAnchor.month);
      final upper = DateTime(monthAnchor.year, monthAnchor.month + 1);
      return day.isBefore(upper) && endsAt!.isAfter(lower);
    }
    final a = dayOf(day);
    final m = dayOf(monthAnchor);''')
s=s.replace('createdAt: createdAt,', 'createdAt: createdAt, endsAt: endsAt,');p.write_text(s)
p=r/'data/repositories/api_repositories.dart';s=p.read_text().replace('categoryId: \'\', location:', "endsAt: end, categoryId: '', location:");p.write_text(s)
p=r/'features/schedule/providers/schedule_providers.dart';s=p.read_text()
start=s.index('  for (final e in monthEntries) {');end=s.index('  return map;',start)
s=s[:start]+'''  final month = ref.watch(visibleMonthProvider);
  final lastDay = DateTime(month.year, month.month + 1, 0).day;
  for (var day = 1; day <= lastDay; day++) {
    final key = DateTime(month.year, month.month, day);
    final entries = monthEntries.where((e) => e.isOnDay(key)).toList();
    if (entries.isNotEmpty) map[key] = entries;
  }
'''+s[end:];p.write_text(s)
