from pathlib import Path
for folder,file,cls,arg,entity in [('tasks','task','TaskFormScreen','taskId','tasks'),('schedule','schedule','ScheduleFormScreen','entryId','schedules'),('notes','note','NoteFormScreen','noteId','notes'),('habits','habit','HabitFormScreen','habitId','habits')]:
 p=Path(f'lib/features/{folder}/screens/{file}_form_screen.dart')
 p.write_text(f'''import 'package:flutter/material.dart';
import '../../../shared/widgets/api_entity_form.dart';

class {cls} extends StatelessWidget {{
  const {cls}({{super.key, this.{arg}}});
  final String? {arg};
  @override
  Widget build(BuildContext context) => ApiEntityForm(entity: '{entity}', id: {arg});
}}
''')
