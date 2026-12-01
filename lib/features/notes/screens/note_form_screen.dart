import 'package:flutter/material.dart';

import '../../../shared/widgets/api_entity_form.dart';

class NoteFormScreen extends StatelessWidget {
  const NoteFormScreen({super.key, this.noteId});
  final String? noteId;
  @override
  Widget build(BuildContext context) =>
      ApiEntityForm(entity: 'notes', id: noteId);
}
