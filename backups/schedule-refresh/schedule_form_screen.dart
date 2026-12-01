import 'package:flutter/material.dart';

import '../../../shared/widgets/api_entity_form.dart';

class ScheduleFormScreen extends StatelessWidget {
  const ScheduleFormScreen({super.key, this.entryId});
  final String? entryId;
  @override
  Widget build(BuildContext context) =>
      ApiEntityForm(entity: 'schedules', id: entryId);
}
