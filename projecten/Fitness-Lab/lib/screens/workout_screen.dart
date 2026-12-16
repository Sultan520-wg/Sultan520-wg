import 'package:flutter/material.dart';

import '../models/fitness_profile.dart';
import '../services/workout_planner.dart';
import '../theme/app_theme.dart';

class WorkoutScreen extends StatelessWidget {
  const WorkoutScreen({required this.goal, super.key});

  final FitnessGoal goal;

  @override
  Widget build(BuildContext context) {
    final plan = WorkoutPlanner.forGoal(goal);
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
      children: [
        Text(
          'JOUW TRAININGSPLAN',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppColors.lime,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          plan.title,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 5),
        Text(plan.subtitle, style: const TextStyle(color: AppColors.muted)),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border.all(color: AppColors.line),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              const Icon(Icons.schedule_rounded,
                  color: AppColors.lime, size: 20),
              const SizedBox(width: 9),
              Text('${plan.durationMinutes} min',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(width: 20),
              const Icon(Icons.fitness_center_outlined,
                  color: AppColors.teal, size: 19),
              const SizedBox(width: 9),
              Text('${plan.exercises.length} oefeningen',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              const Spacer(),
              Text(goal.label,
                  style: const TextStyle(color: AppColors.muted, fontSize: 12)),
            ],
          ),
        ),
        const SizedBox(height: 21),
        ...plan.exercises.indexed.map((entry) {
          final (index, exercise) = entry;
          return Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border.all(color: AppColors.line),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 30,
                    child: Text(
                      (index + 1).toString().padLeft(2, '0'),
                      style: const TextStyle(
                        color: AppColors.lime,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(exercise.name,
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text(
                          '${exercise.sets} sets  ·  ${exercise.repetitions} herhalingen',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppColors.muted,
                                  ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    exercise.note,
                    textAlign: TextAlign.end,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.teal,
                        ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}
