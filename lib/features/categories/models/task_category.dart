import 'package:flutter/material.dart';

/// A task category (label + color). Phase 4 ships a fixed mock set —
/// full category management (create / rename / recolor / delete) arrives
/// in the dedicated Categories phase.
class TaskCategory {
  const TaskCategory({
    required this.id,
    required this.name,
    required this.color,
  });

  final String id;
  final String name;
  final Color color;
}
