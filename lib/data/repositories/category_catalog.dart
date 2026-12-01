import 'package:flutter/material.dart';

import '../../features/categories/models/task_category.dart';

abstract final class CategoryCatalog {
  static const uncategorized = TaskCategory(
    id: '',
    name: 'Tanpa kategori',
    color: Color(0xFF6B7280),
  );
  static List<TaskCategory> _items = [];
  static List<TaskCategory> get all => [uncategorized, ..._items];
  static void clear() => _items = [];
  static void load(List<Map<String, dynamic>> rows) {
    _items = rows
        .map(
          (row) => TaskCategory(
            id: row['id'].toString(),
            name: row['name'] as String,
            color: Color(
              int.parse(
                'FF${(row['color'] as String).replaceFirst('#', '')}',
                radix: 16,
              ),
            ),
          ),
        )
        .toList();
  }

  static TaskCategory byId(String id) =>
      _items.firstWhere((c) => c.id == id, orElse: () => uncategorized);
}
