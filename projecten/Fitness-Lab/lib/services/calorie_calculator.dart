import '../models/fitness_profile.dart';
import '../models/nutrition_targets.dart';

class CalorieCalculator {
  const CalorieCalculator._();

  static double calculateBmr(FitnessProfile profile) {
    final sexAdjustment = profile.sex == BiologicalSex.male ? 5 : -161;
    return 10 * profile.weightKg +
        6.25 * profile.heightCm -
        5 * profile.age +
        sexAdjustment;
  }

  static NutritionTargets calculateTargets(FitnessProfile profile) {
    final maintenanceCalories =
        calculateBmr(profile) * profile.activityLevel.multiplier;
    final goalAdjustment = switch (profile.goal) {
      FitnessGoal.loseWeight => -500,
      FitnessGoal.gainWeight => 300,
      FitnessGoal.maintain => 0,
    };
    final calorieTarget = (maintenanceCalories + goalAdjustment)
        .round()
        .clamp(1000, 8000)
        .toInt();

    final (proteinShare, carbohydrateShare, fatShare) = switch (profile.goal) {
      FitnessGoal.loseWeight => (0.35, 0.40, 0.25),
      FitnessGoal.gainWeight => (0.25, 0.50, 0.25),
      FitnessGoal.maintain => (0.30, 0.45, 0.25),
    };

    return NutritionTargets(
      calories: calorieTarget,
      proteinGrams: (calorieTarget * proteinShare / 4).round(),
      carbohydrateGrams: (calorieTarget * carbohydrateShare / 4).round(),
      fatGrams: (calorieTarget * fatShare / 9).round(),
    );
  }
}
