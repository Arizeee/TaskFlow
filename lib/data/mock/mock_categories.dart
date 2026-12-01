import '../../../core/theme/app_colors.dart';
import '../../features/categories/models/task_category.dart';

/// Fixed category set for Phase 4. Stored here (not in a feature) until the
/// Categories phase replaces it with a manageable repository.
abstract final class MockCategories {
  static final List<TaskCategory> _all = [
    TaskCategory(
      id: 'cat-study',
      name: 'Study',
      color: AppColors.categoryPalette[0],
    ),
    TaskCategory(
      id: 'cat-work',
      name: 'Work',
      color: AppColors.categoryPalette[1],
    ),
    TaskCategory(
      id: 'cat-personal',
      name: 'Personal',
      color: AppColors.categoryPalette[2],
    ),
    TaskCategory(
      id: 'cat-org',
      name: 'Organization',
      color: AppColors.categoryPalette[3],
    ),
    TaskCategory(
      id: 'cat-health',
      name: 'Health',
      color: AppColors.categoryPalette[4],
    ),
    TaskCategory(
      id: 'cat-other',
      name: 'Others',
      color: AppColors.categoryPalette[5],
    ),
  ];

  static List<TaskCategory> get all => List.unmodifiable(_all);

  static TaskCategory byId(String id) =>
      _all.firstWhere((c) => c.id == id, orElse: () => _all.last);
}
