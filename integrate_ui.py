from pathlib import Path
r=Path('lib')
p=r/'features/auth/screens/login_screen.dart';s=p.read_text()
s="import '../../../shared/widgets/api_feedback.dart';\nimport '../../../shared/utils/form_validators.dart';\n"+s
s=s.replace('  bool _rememberMe = false;','')
s=s.replace('Future<void> _submit() async {', 'Future<void> _submit() => apiAction(context, _submitImpl);\n\n  Future<void> _submitImpl() async {\n    if (!(_formKey.currentState?.validate() ?? false)) return;')
s=s.replace("hint: 'Minimum 6 characters'", "hint: 'Password akun'")
s=s.replace("keyboardType: TextInputType.emailAddress,", "keyboardType: TextInputType.emailAddress,\n                validator: FormValidators.email,")
s=s.replace('obscureText: true,', "obscureText: true,\n                validator: (v) => v == null || v.isEmpty ? 'Masukkan password' : null,")
start=s.index('        Row(\n          children: [\n            SizedBox(')
end=s.index('        const SizedBox(height: AppSpacing.xl),',start)
s=s[:start]+s[end:]
s=s.replace('Demo mode: tap Sign In to continue. Email and password are optional.', 'Gunakan akun Laravel. Sesi berakhir saat halaman dimuat ulang.')
s=s.replace('/// Temporary demo sign-in until the authentication API is connected.', '/// Sign in with Laravel Sanctum.')
s=s.replace('    // Remember me is stored in-memory only during the mock phase.','')
p.write_text(s)
p=r/'features/auth/screens/register_screen.dart';s=p.read_text();s="import '../../../shared/widgets/api_feedback.dart';\n"+s
s=s.replace('Future<void> _submit() async {', 'Future<void> _submit() => apiAction(context, _submitImpl);\n\n  Future<void> _submitImpl() async {')
s=s.replace('Minimum 6 characters','Minimum 8 characters').replace('Account created - please sign in.', 'Akun berhasil dibuat.')
s=s.replace('    if (mounted) context.go(AppRoutes.login, extra: email);','    // Router redirects after the registration token is accepted.')
p.write_text(s)
p=r/'shared/utils/form_validators.dart';s=p.read_text().replace('length < 6', 'length < 8').replace('6 characters','8 characters');p.write_text(s)
p=r/'shared/widgets/app_submit_button.dart';s=p.read_text().replace('    } finally {', "    } catch (error) {\n      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));\n    } finally {");p.write_text(s)
# Errors must not appear as an empty list.
for folder,file,asyncname,provider in [('tasks','tasks','tasksAsync','tasksProvider'),('notes','notes','notesAsync','notesProvider'),('habits','habits','habitsAsync','habitsProvider'),('schedule','schedule','entriesAsync','scheduleEntriesProvider')]:
 p=r/f'features/{folder}/screens/{file}_screen.dart';s=p.read_text()
 s="import '../../../shared/widgets/api_feedback.dart';\n"+s
 marker='    return Scaffold('
 guard=f'''    if ({asyncname}.hasError) return Scaffold(body: ApiFailure(
      error: {asyncname}.error, retry: () => ref.invalidate({provider})));
'''
 if f'final {asyncname} =' in s: s=s.replace(marker,guard+marker,1)
 s=s.replace('onToggle: (id) => tasksNotifier.toggle(id)', 'onToggle: (id) => apiAction(context, () => tasksNotifier.toggle(id))')
 s=s.replace('onToggle: () => ref\n                            .read(habitsProvider.notifier)\n                            .toggleDay(habits[i].id)', 'onToggle: () => apiAction(context, () => ref.read(habitsProvider.notifier).toggleDay(habits[i].id))')
 s=s.replace('onPin: ', 'onPin: ')
 p.write_text(s)
p=r/'features/habits/widgets/habit_card.dart';s=p.read_text().replace('DateTime.now()', 'DateTime.now().toUtc()')
s=s.replace('formatStreak(streak)', "streak > 0 ? '$streak ${habit.frequency == 'weekly' ? 'minggu' : 'hari'} beruntun' : 'Mulai hari ini'")
s=s.replace('onTap: onToggle,', "onTap: () { if (habit.todayStatus == 'not_checked_in') onToggle(); },")
s=s.replace("import '../providers/habits_providers.dart';\n",'')
p.write_text(s)
