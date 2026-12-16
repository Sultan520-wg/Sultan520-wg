import '../models/fitness_profile.dart';

class Exercise {
  const Exercise({
    required this.name,
    required this.sets,
    required this.repetitions,
    required this.note,
  });

  final String name;
  final int sets;
  final String repetitions;
  final String note;
}

class WorkoutPlan {
  const WorkoutPlan({
    required this.title,
    required this.subtitle,
    required this.durationMinutes,
    required this.exercises,
  });

  final String title;
  final String subtitle;
  final int durationMinutes;
  final List<Exercise> exercises;
}

class WorkoutPlanner {
  const WorkoutPlanner._();

  static WorkoutPlan forGoal(FitnessGoal goal) => switch (goal) {
        FitnessGoal.loseWeight => const WorkoutPlan(
            title: 'Metabolic full body',
            subtitle: 'Kracht en conditie in balans',
            durationMinutes: 42,
            exercises: [
              Exercise(name: 'Goblet squat', sets: 3, repetitions: '12', note: 'Rust 60 sec'),
              Exercise(name: 'Push-up', sets: 3, repetitions: '10-12', note: 'Gecontroleerd tempo'),
              Exercise(name: 'Dumbbell row', sets: 3, repetitions: '12 per kant', note: 'Rust 45 sec'),
              Exercise(name: 'Reverse lunge', sets: 3, repetitions: '10 per kant', note: 'Houd je romp stabiel'),
              Exercise(name: 'Mountain climber', sets: 3, repetitions: '30 sec', note: 'Vlot, maar strak'),
            ],
          ),
        FitnessGoal.gainWeight => const WorkoutPlan(
            title: 'Progressive strength',
            subtitle: 'Zware compounds, rustige opbouw',
            durationMinutes: 55,
            exercises: [
              Exercise(name: 'Barbell squat', sets: 4, repetitions: '6-8', note: 'Rust 2 min'),
              Exercise(name: 'Bench press', sets: 4, repetitions: '6-8', note: 'Rust 2 min'),
              Exercise(name: 'Romanian deadlift', sets: 3, repetitions: '8-10', note: 'Rust 90 sec'),
              Exercise(name: 'Lat pulldown', sets: 3, repetitions: '8-10', note: 'Volledige range'),
              Exercise(name: 'Dumbbell shoulder press', sets: 3, repetitions: '8-10', note: 'Rust 90 sec'),
            ],
          ),
        FitnessGoal.maintain => const WorkoutPlan(
            title: 'Balanced strength',
            subtitle: 'Een sterke basis voor elke week',
            durationMinutes: 45,
            exercises: [
              Exercise(name: 'Deadlift', sets: 3, repetitions: '8', note: 'Rust 90 sec'),
              Exercise(name: 'Incline dumbbell press', sets: 3, repetitions: '10', note: 'Rust 60 sec'),
              Exercise(name: 'Split squat', sets: 3, repetitions: '10 per kant', note: 'Rust 60 sec'),
              Exercise(name: 'Seated cable row', sets: 3, repetitions: '10-12', note: 'Knijp je schouderbladen samen'),
              Exercise(name: 'Plank', sets: 3, repetitions: '40 sec', note: 'Rust 45 sec'),
            ],
          ),
      };
}