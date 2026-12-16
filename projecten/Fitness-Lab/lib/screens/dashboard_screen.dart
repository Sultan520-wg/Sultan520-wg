import 'package:flutter/material.dart';

import '../models/fitness_profile.dart';
import '../models/nutrition_targets.dart';
import '../services/calorie_calculator.dart';
import '../theme/app_theme.dart';
import '../widgets/calorie_ring.dart';
import '../widgets/macro_progress.dart';
import 'workout_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    required this.profile,
    required this.intake,
    required this.recentMeal,
    required this.onOpenScanner,
    super.key,
  });

  final FitnessProfile profile;
  final NutritionIntake intake;
  final MealNutrition? recentMeal;
  final VoidCallback onOpenScanner;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedTab = 0;

  @override
  Widget build(BuildContext context) {
    final targets = CalorieCalculator.calculateTargets(widget.profile);
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.bolt, color: AppColors.lime, size: 22),
            const SizedBox(width: 7),
            Text(
              'CALIBRE',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Scan een maaltijd',
            onPressed: widget.onOpenScanner,
            icon: const Icon(Icons.photo_camera_outlined),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: _selectedTab == 0
            ? _DashboardHome(
                profile: widget.profile,
                targets: targets,
                intake: widget.intake,
                recentMeal: widget.recentMeal,
                onOpenScanner: widget.onOpenScanner,
              )
            : WorkoutScreen(goal: widget.profile.goal),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (index) => setState(() => _selectedTab = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.grid_view_rounded),
            selectedIcon: Icon(Icons.grid_view_rounded, color: AppColors.lime),
            label: 'Vandaag',
          ),
          NavigationDestination(
            icon: Icon(Icons.fitness_center_outlined),
            selectedIcon: Icon(Icons.fitness_center, color: AppColors.lime),
            label: 'Training',
          ),
        ],
      ),
    );
  }
}

class _DashboardHome extends StatelessWidget {
  const _DashboardHome({
    required this.profile,
    required this.targets,
    required this.intake,
    required this.recentMeal,
    required this.onOpenScanner,
  });

  final FitnessProfile profile;
  final NutritionTargets targets;
  final NutritionIntake intake;
  final MealNutrition? recentMeal;
  final VoidCallback onOpenScanner;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 28),
      children: [
        Text(
          'DAGOVERZICHT  /  ${profile.goal.label.toUpperCase()}',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppColors.lime,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.7,
              ),
        ),
        const SizedBox(height: 7),
        Text(
          'Goed bezig.',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'CALORIEËN VANDAAG',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.muted,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
              ),
              const SizedBox(height: 15),
              LayoutBuilder(
                builder: (context, constraints) {
                  final ringSize = constraints.maxWidth < 300 ? 132.0 : 150.0;
                  return Row(
                    children: [
                      CalorieRing(
                        consumed: intake.calories,
                        target: targets.calories,
                        size: ringSize,
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${intake.calories}',
                              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                            Text(
                              'geconsumeerd',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppColors.muted,
                                  ),
                            ),
                            const SizedBox(height: 15),
                            Text(
                              '${targets.calories} kcal',
                              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            Text(
                              'dagdoel',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppColors.muted,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 25),
        _sectionHeading(context, 'Macro’s', 'Dagelijkse verdeling'),
        const SizedBox(height: 15),
        MacroProgress(
          label: 'Eiwit',
          consumed: intake.proteinGrams,
          target: targets.proteinGrams,
          color: AppColors.lime,
        ),
        const SizedBox(height: 16),
        MacroProgress(
          label: 'Koolhydraten',
          consumed: intake.carbohydrateGrams,
          target: targets.carbohydrateGrams,
          color: AppColors.teal,
        ),
        const SizedBox(height: 16),
        MacroProgress(
          label: 'Vet',
          consumed: intake.fatGrams,
          target: targets.fatGrams,
          color: AppColors.coral,
        ),
        const SizedBox(height: 27),
        _sectionHeading(context, 'Maaltijden', 'Vandaag'),
        const SizedBox(height: 12),
        if (recentMeal == null)
          InkWell(
            onTap: onOpenScanner,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.line),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.add_a_photo_outlined, color: AppColors.lime),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Maak een foto om je eerste maaltijd toe te voegen',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.muted,
                          ),
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: AppColors.muted),
                ],
              ),
            ),
          )
        else
          Container(
            padding: const EdgeInsets.symmetric(vertical: 13),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.line)),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceRaised,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.restaurant_outlined, color: AppColors.teal),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(recentMeal!.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 3),
                      Text(
                        '${recentMeal!.proteinGrams}g eiwit  ·  ${recentMeal!.carbohydrateGrams}g koolhydraten  ·  ${recentMeal!.fatGrams}g vet',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.muted,
                            ),
                      ),
                    ],
                  ),
                ),
                Text('${recentMeal!.calories} kcal', style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _sectionHeading(BuildContext context, String title, String detail) => Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const Spacer(),
          Text(
            detail,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.muted),
          ),
        ],
      );
}