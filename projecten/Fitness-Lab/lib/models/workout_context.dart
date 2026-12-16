import 'package:flutter/foundation.dart';

/// A small, privacy-conscious summary of completed work for the AI coach.
@immutable
class WorkoutSetContext {
  const WorkoutSetContext({
    required this.exercise,
    required this.weightKg,
    required this.repetitions,
    required this.isWarmup,
  });

  final String exercise;
  final double weightKg;
  final int repetitions;
  final bool isWarmup;

  Map<String, Object> toJson() => {
    'exercise': exercise,
    'weightKg': weightKg,
    'repetitions': repetitions,
    'isWarmup': isWarmup,
  };
}

@immutable
class WorkoutCoachContext {
  const WorkoutCoachContext({this.completedSets = const []});

  final List<WorkoutSetContext> completedSets;

  int get completedSetCount => completedSets.length;

  Map<String, Object> toJson() => {
    'completedSetCount': completedSetCount,
    'sets': completedSets.map((set) => set.toJson()).toList(),
  };
}
