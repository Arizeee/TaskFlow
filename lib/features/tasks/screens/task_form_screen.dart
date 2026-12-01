import 'package:flutter/material.dart';

import '../../../shared/widgets/api_entity_form.dart';

class TaskFormScreen extends StatelessWidget {
  const TaskFormScreen({super.key, this.taskId, this.initialDeadline});
  final String? taskId;
  final String? initialDeadline;
  @override
  Widget build(BuildContext context) => ApiEntityForm(
    entity: 'tasks',
    id: taskId,
    initialTaskDeadline: initialDeadline,
  );
}
