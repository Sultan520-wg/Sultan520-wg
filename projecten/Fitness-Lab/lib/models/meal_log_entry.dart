import 'package:flutter/foundation.dart';

import 'nutrition_targets.dart';

enum MealCategory { breakfast, lunch, dinner, snack }

@immutable
class MealLogEntry {
  const MealLogEntry({
    required this.meal,
    required this.category,
    required this.loggedAt,
  });

  final MealNutrition meal;
  final MealCategory category;
  final DateTime loggedAt;

  Map<String, Object> toJson() => {
        'meal': meal.toJson(),
        'category': category.name,
        'loggedAt': loggedAt.millisecondsSinceEpoch,
      };

  static MealLogEntry? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final mealValue = raw['meal'];
    final categoryName = raw['category'];
    final timestamp = raw['loggedAt'];
    if (mealValue is! Map || timestamp is! int || timestamp <= 0) return null;
    MealCategory? category;
    for (final value in MealCategory.values) {
      if (value.name == categoryName) {
        category = value;
        break;
      }
    }
    if (category == null) return null;
    try {
      final meal = MealNutrition.fromJson(Map<String, dynamic>.from(mealValue));
      return MealLogEntry(
        meal: meal,
        category: category,
        loggedAt: DateTime.fromMillisecondsSinceEpoch(timestamp),
      );
    } catch (_) {
      return null;
    }
  }
}
