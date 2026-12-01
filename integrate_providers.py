from pathlib import Path
import re
r=Path('lib')
specs=[('tasks','tasks','Tasks','Task','task','tasksProvider','fetchTasks','addTask','updateTask','deleteTask'),('notes','notes','Notes','Note','note','notesProvider','fetchNotes','addNote','updateNote','deleteNote'),('schedule','schedule','Schedule','ScheduleEntry','schedule','scheduleEntriesProvider','fetchEntries','addEntry','updateEntry','deleteEntry'),('habits','habits','Habits','Habit','habit','habitsProvider','fetchHabits','addHabit','updateHabit','deleteHabit')]
for folder,filename,cls,model,repo,provider,fetch,add,update,delete in specs:
 p=r/f'features/{folder}/providers/{filename}_providers.dart';s=p.read_text()
 s=s.replace(f"../../../data/mock/mock_{repo}_repository.dart",'../../../data/repositories/api_repositories.dart')
 s="import '../../../core/network/api_client.dart';\nimport '../../../core/network/data_revision.dart';\nimport '../../auth/providers/auth_provider.dart';\n"+s
 s=s.replace(f'Mock{repo.title()}Repository()', f'Api{repo.title()}Repository(ref.watch(apiClientProvider))')
 start=s.index(f'class {cls}Notifier')
 end=s.index(f'final {provider}',start)
 toggle=''
 if repo=='task':
  toggle="""Future<void> toggle(String id) async {
    if (!_busy.add(id)) return;
    try {
      final item = _current.firstWhere((e) => e.id == id);
      await ref.read(apiClientProvider).request('PATCH', '/tasks/$id/status',
        data: {'status': item.isDone ? 'pending' : 'completed'});
      await reload();
    } finally { _busy.remove(id); }
  }
"""
 if repo=='note':
  toggle="""Future<void> togglePin(String id) async {
    if (!_busy.add(id)) return;
    try {
      final item = _current.firstWhere((e) => e.id == id);
      await ref.read(apiClientProvider).request('PATCH', '/notes/$id/pin',
        data: {'is_pinned': !item.isPinned});
      await reload();
    } finally { _busy.remove(id); }
  }
"""
 if repo=='habit':
  toggle="""Future<void> toggleDay(String id, {DateTime? day}) async {
    if (!_busy.add(id)) return;
    try {
      final item = _current.firstWhere((e) => e.id == id);
      if (item.todayStatus != 'not_checked_in') {
        throw const ApiException('Check-in hari ini sudah tercatat dan tidak dapat dibatalkan.');
      }
      await ref.read(apiClientProvider).request('POST', '/habits/$id/check-in',
        data: {'status': 'completed', if (day != null) 'checkin_date': Habit.dayKey(day.toUtc())});
      await reload();
    } finally { _busy.remove(id); }
  }
"""
 new=f'''class {cls}Notifier extends AsyncNotifier<List<{model}>> {{
  final _busy = <String>{{}};
  @override
  Future<List<{model}>> build() {{
    final user = ref.watch(authProvider);
    if (user == null) return Future.value([]);
    return ref.watch({repo}RepositoryProvider).{fetch}();
  }}
  List<{model}> get _current => state.valueOrNull ?? const <{model}>[];
  Future<void> reload() async {{
    final userId = ref.read(authProvider)?.id;
    final items = await ref.read({repo}RepositoryProvider).{fetch}();
    if (userId != ref.read(authProvider)?.id) return;
    state = AsyncData(items);
    ref.read(dataRevisionProvider.notifier).state++;
  }}
  Future<{model}> add({model} draft) async {{
    final created = await ref.read({repo}RepositoryProvider).{add}(draft);
    await reload();
    return created;
  }}
  Future<void> save({model} item) async {{
    await ref.read({repo}RepositoryProvider).{update}(item);
    await reload();
  }}
  Future<{model}> remove(String id) async {{
    final item = _current.firstWhere((e) => e.id == id);
    await ref.read({repo}RepositoryProvider).{delete}(id);
    await reload();
    return item;
  }}
  Future<void> restore({model} item) async => throw const ApiException('Penghapusan tidak dapat dibatalkan.');
  {toggle}
}}

'''
 s=s[:start]+new+s[end:]
 if repo=='habit':
  s=s.replace('DateTime.now()', 'DateTime.now().toUtc()')
  s=s.replace("habits.map((h) => h.currentStreak(now)).reduce(math.max)", "habits.where((h) => h.frequency == 'daily').map((h) => h.currentStreak(now)).fold(0, math.max)")
 p.write_text(s)
