import 'package:flutter_test/flutter_test.dart';

import 'package:calibre_fitness/models/fitness_profile.dart';
import 'package:calibre_fitness/services/calorie_calculator.dart';
import 'package:calibre_fitness/services/workout_planner.dart';

void main() {
  const maleProfile = FitnessProfile(
    goal: FitnessGoal.maintain,
    sex: BiologicalSex.male,
    weightKg: 80,
    heightCm: 180,
    age: 30,
    activityLevel: ActivityLevel.moderate,
  );

  test('calculates male BMR with Mifflin-St Jeor', () {
    expect(CalorieCalculator.calculateBmr(maleProfile), 1780);
  });

  test('calculates female BMR with Mifflin-St Jeor', () {
    const femaleProfile = FitnessProfile(
      goal: FitnessGoal.maintain,
      sex: BiologicalSex.female,
      weightKg: 80,
      heightCm: 180,
      age: 30,
      activityLevel: ActivityLevel.moderate,
    );
    expect(CalorieCalculator.calculateBmr(femaleProfile), 1614);
  });

  test('applies activity multiplier and goal adjustment', () {
    final targets = CalorieCalculator.calculateTargets(maleProfile);
    expect(targets.calories, 2759);

    final weightLoss = CalorieCalculator.calculateTargets(
      const FitnessProfile(
        goal: FitnessGoal.loseWeight,
        sex: BiologicalSex.male,
        weightKg: 80,
        heightCm: 180,
        age: 30,
        activityLevel: ActivityLevel.moderate,
      ),
    );
    expect(weightLoss.calories, 2259);
    expect(weightLoss.proteinGrams, 198);
    expect(weightLoss.carbohydrateGrams, 226);
    expect(weightLoss.fatGrams, 63);
  });

  test('changes the workout plan with the selected goal', () {
    final lossPlan = WorkoutPlanner.forGoal(FitnessGoal.loseWeight);
    final gainPlan = WorkoutPlanner.forGoal(FitnessGoal.gainWeight);

    expect(lossPlan.title, isNot(gainPlan.title));
    expect(lossPlan.exercises, isNotEmpty);
    expect(gainPlan.exercises.every((exercise) => exercise.sets >= 3), isTrue);
  });
}