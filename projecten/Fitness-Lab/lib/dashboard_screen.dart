import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'app_localizations.dart';
import 'models/fitness_profile.dart';
import 'models/meal_log_entry.dart';
import 'models/nutrition_targets.dart';
import 'services/calorie_calculator.dart';
import 'services/health_service.dart';
import 'services/meal_text_parser.dart';
import 'theme/app_theme.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    required this.profile,
    required this.intake,
    required this.recentMeal,
    required this.onOpenScanner,
    required this.onLogMeal,
    required this.onLogMealEntry,
    required this.onRepeatMeal,
    required this.diaryEntries,
    required this.savedMeals,
    required this.onToggleSavedMeal,
    required this.healthSnapshot,
    required this.healthSyncing,
    required this.onSyncHealth,
    super.key,
  });

  final FitnessProfile profile;
  final NutritionIntake intake;
  final MealNutrition? recentMeal;
  final VoidCallback onOpenScanner;
  final ValueChanged<MealNutrition> onLogMeal;
  final ValueChanged<MealLogEntry> onLogMealEntry;
  final ValueChanged<MealLogEntry> onRepeatMeal;
  final List<MealLogEntry> diaryEntries;
  final List<MealNutrition> savedMeals;
  final ValueChanged<MealNutrition> onToggleSavedMeal;
  final HealthSnapshot healthSnapshot;
  final bool healthSyncing;
  final VoidCallback onSyncHealth;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final targets = CalorieCalculator.calculateTargets(profile);
    final activityFuel = healthSnapshot.activeCalories.clamp(0, 600);
    final sleepFuel = healthSnapshot.recoveryCalories;
    final dailyCalorieTarget = targets.calories + activityFuel + sleepFuel;
    final dashboardTargets = NutritionTargets(
      calories: dailyCalorieTarget,
      proteinGrams: targets.proteinGrams,
      carbohydrateGrams: targets.carbohydrateGrams + (sleepFuel ~/ 4),
      fatGrams: targets.fatGrams,
      sodiumMg: targets.sodiumMg,
      potassiumMg: targets.potassiumMg,
      sugarGrams: targets.sugarGrams,
      fiberGrams: targets.fiberGrams,
    );
    final remaining = (dailyCalorieTarget - intake.calories)
        .clamp(0, 100000)
        .toInt();
    final progress = dailyCalorieTarget <= 0
        ? 0.0
        : (intake.calories / dailyCalorieTarget).clamp(0.0, 1.0).toDouble();
    final width = MediaQuery.sizeOf(context).width;
    final horizontalPadding = width >= 900 ? 38.0 : 20.0;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        horizontalPadding,
        26,
        horizontalPadding,
        34,
      ),
      children: [
        Text(
          l10n.text('nutritionLabel'),
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: Theme.of(context).colorScheme.primary,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.text('dashboardTitle'),
          style: Theme.of(
            context,
          ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 7),
        Text(
          l10n.text('dashboardSubtitle'),
          style: const TextStyle(color: AppColors.muted, height: 1.5),
        ),
        const SizedBox(height: 18),
        _HealthSummaryCard(
          snapshot: healthSnapshot,
          syncing: healthSyncing,
          recoveryCalories: activityFuel + sleepFuel,
          onSync: onSyncHealth,
        ),
        const SizedBox(height: 22),
        LayoutBuilder(
          builder: (context, constraints) {
            final calorie = _CalorieCard(
              target: dailyCalorieTarget,
              consumed: intake.calories,
              remaining: remaining,
              progress: progress,
            );
            final macros = _MacroCard(
              targets: dashboardTargets,
              intake: intake,
            );
            if (constraints.maxWidth >= 760) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(flex: 5, child: calorie),
                  const SizedBox(width: 14),
                  Expanded(flex: 6, child: macros),
                ],
              );
            }
            return Column(
              children: [calorie, const SizedBox(height: 12), macros],
            );
          },
        ),
        const SizedBox(height: 14),
        _MicroCard(targets: targets, intake: intake),
        const SizedBox(height: 25),
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.text('foodDiary'),
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            Text(
              l10n.text('todayLabel'),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppColors.muted,
                letterSpacing: 1,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 11),
        Row(
          children: [
            Expanded(
              child: _ActionCard(
                icon: Icons.add_rounded,
                title: l10n.text('logFood'),
                detail: l10n.text('logFoodDetail'),
                onTap: () => _showFoodEntry(context),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: _ActionCard(
                icon: Icons.center_focus_strong_rounded,
                title: l10n.text('scanMeal'),
                detail: l10n.text('scanMealDetail'),
                onTap: onOpenScanner,
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Text(
          l10n.text('quickLog'),
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 13),
        _CatalogGroup(
          title: l10n.text('middleEastern'),
          foods: _foodCatalog
              .where((item) => item.region == _FoodRegion.middleEastern)
              .toList(),
          onLog: onLogMeal,
        ),
        const SizedBox(height: 13),
        _CatalogGroup(
          title: l10n.text('western'),
          foods: _foodCatalog
              .where((item) => item.region == _FoodRegion.everyday)
              .toList(),
          onLog: onLogMeal,
        ),
        if (savedMeals.isNotEmpty) ...[
          const SizedBox(height: 22),
          Text(
            _mealUiLabel(context, 'Saved meals & recipes', 'Favorieten en recepten', 'الوجبات والوصفات المحفوظة'),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          ...savedMeals.take(12).map((meal) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _SavedMealRow(
                  meal: meal,
                  onLog: () => onLogMeal(meal),
                  onRemove: () => onToggleSavedMeal(meal),
                ),
              )),
        ],
        const SizedBox(height: 22),
        _MealDiarySection(
          entries: diaryEntries,
          savedMeals: savedMeals,
          onRepeat: onRepeatMeal,
          onToggleSaved: onToggleSavedMeal,
        ),
        if (recentMeal != null) ...[
          const SizedBox(height: 22),
          Text(
            l10n.text('mostRecent'),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.muted,
              letterSpacing: 1,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 9),
          _RecentMealCard(meal: recentMeal!),
        ],
      ],
    );
  }

  Future<void> _showFoodEntry(BuildContext context) async {
    final entry = await showDialog<MealLogEntry>(
      context: context,
      builder: (_) => const _FoodEntryDialog(),
    );
    if (entry != null) onLogMealEntry(entry);
  }
}

String _mealUiLabel(BuildContext context, String en, String nl, String ar) {
  return switch (AppLocalizations.of(context).locale.languageCode) {
    'nl' => nl,
    'ar' => ar,
    _ => en,
  };
}

String _mealCategoryLabel(BuildContext context, MealCategory category) {
  return switch (category) {
    MealCategory.breakfast => _mealUiLabel(context, 'Breakfast', 'Ontbijt', 'الفطور'),
    MealCategory.lunch => _mealUiLabel(context, 'Lunch', 'Lunch', 'الغداء'),
    MealCategory.dinner => _mealUiLabel(context, 'Dinner', 'Avondeten', 'العشاء'),
    MealCategory.snack => _mealUiLabel(context, 'Snacks', 'Snacks', 'وجبات خفيفة'),
  };
}

bool _sameMeal(MealNutrition first, MealNutrition second) =>
    first.name == second.name &&
    first.calories == second.calories &&
    first.proteinGrams == second.proteinGrams &&
    first.carbohydrateGrams == second.carbohydrateGrams &&
    first.fatGrams == second.fatGrams &&
    first.sodiumMg == second.sodiumMg &&
    first.potassiumMg == second.potassiumMg &&
    first.sugarGrams == second.sugarGrams &&
    first.fiberGrams == second.fiberGrams;

class _MealDiarySection extends StatelessWidget {
  const _MealDiarySection({
    required this.entries,
    required this.savedMeals,
    required this.onRepeat,
    required this.onToggleSaved,
  });

  final List<MealLogEntry> entries;
  final List<MealNutrition> savedMeals;
  final ValueChanged<MealLogEntry> onRepeat;
  final ValueChanged<MealNutrition> onToggleSaved;

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    final yesterday = today.subtract(const Duration(days: 1));
    final todayEntries = entries
        .where((entry) => DateUtils.isSameDay(entry.loggedAt, today))
        .toList()
      ..sort((a, b) => b.loggedAt.compareTo(a.loggedAt));
    final yesterdayEntries = entries
        .where((entry) => DateUtils.isSameDay(entry.loggedAt, yesterday))
        .toList()
      ..sort((a, b) => b.loggedAt.compareTo(a.loggedAt));
    if (todayEntries.isEmpty && yesterdayEntries.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _mealUiLabel(context, 'Meal diary', 'Maaltijdendagboek', 'سجل الوجبات'),
          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 9),
        if (todayEntries.isNotEmpty)
          _MealDayGroup(
            title: _mealUiLabel(context, 'Today', 'Vandaag', 'اليوم'),
            entries: todayEntries,
            savedMeals: savedMeals,
            onRepeat: onRepeat,
            onToggleSaved: onToggleSaved,
          ),
        if (yesterdayEntries.isNotEmpty) ...[
          const SizedBox(height: 12),
          _MealDayGroup(
            title: _mealUiLabel(context, 'Yesterday · copy meals to today', 'Gisteren · kopieer maaltijden naar vandaag', 'الأمس · انسخ الوجبة إلى اليوم'),
            entries: yesterdayEntries,
            savedMeals: savedMeals,
            onRepeat: onRepeat,
            onToggleSaved: onToggleSaved,
          ),
        ],
      ],
    );
  }
}

class _MealDayGroup extends StatelessWidget {
  const _MealDayGroup({
    required this.title,
    required this.entries,
    required this.savedMeals,
    required this.onRepeat,
    required this.onToggleSaved,
  });

  final String title;
  final List<MealLogEntry> entries;
  final List<MealNutrition> savedMeals;
  final ValueChanged<MealLogEntry> onRepeat;
  final ValueChanged<MealNutrition> onToggleSaved;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 2, bottom: 7),
            child: Text(title,
                style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          ),
          ...entries.take(30).map((entry) => Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: _DiaryMealRow(
                  entry: entry,
                  saved: savedMeals.any((meal) => _sameMeal(meal, entry.meal)),
                  onRepeat: () => onRepeat(entry),
                  onToggleSaved: () => onToggleSaved(entry.meal),
                ),
              )),
        ],
      );
}

class _DiaryMealRow extends StatelessWidget {
  const _DiaryMealRow({
    required this.entry,
    required this.saved,
    required this.onRepeat,
    required this.onToggleSaved,
  });

  final MealLogEntry entry;
  final bool saved;
  final VoidCallback onRepeat;
  final VoidCallback onToggleSaved;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsetsDirectional.only(start: 13, end: 5, top: 9, bottom: 9),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(entry.meal.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 3),
                  Text(
                    '${_mealCategoryLabel(context, entry.category)} · ${entry.meal.calories} kcal · P ${entry.meal.proteinGrams} g',
                    style: const TextStyle(color: AppColors.muted, fontSize: 11),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: _mealUiLabel(context, 'Save recipe', 'Bewaar recept', 'احفظ الوصفة'),
              onPressed: onToggleSaved,
              icon: Icon(saved ? Icons.star_rounded : Icons.star_border_rounded,
                  color: saved ? AppColors.gold : AppColors.muted, size: 20),
              visualDensity: VisualDensity.compact,
            ),
            IconButton(
              tooltip: _mealUiLabel(context, 'Copy meal', 'Maaltijd kopiëren', 'انسخ الوجبة'),
              onPressed: onRepeat,
              icon: const Icon(Icons.copy_rounded, size: 18),
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      );
}

class _SavedMealRow extends StatelessWidget {
  const _SavedMealRow({required this.meal, required this.onLog, required this.onRemove});

  final MealNutrition meal;
  final VoidCallback onLog;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsetsDirectional.only(start: 13, end: 5, top: 7, bottom: 7),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            const Icon(Icons.restaurant_menu_rounded, color: AppColors.gold, size: 18),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(meal.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text('${meal.calories} kcal · P ${meal.proteinGrams} g',
                      style: const TextStyle(color: AppColors.muted, fontSize: 11)),
                ],
              ),
            ),
            IconButton(onPressed: onRemove, icon: const Icon(Icons.star_rounded, color: AppColors.gold, size: 19)),
            IconButton(onPressed: onLog, icon: const Icon(Icons.add_circle_outline_rounded, size: 19)),
          ],
        ),
      );
}

class _HealthSummaryCard extends StatelessWidget {
  const _HealthSummaryCard({
    required this.snapshot,
    required this.syncing,
    required this.recoveryCalories,
    required this.onSync,
  });

  final HealthSnapshot snapshot;
  final bool syncing;
  final int recoveryCalories;
  final VoidCallback onSync;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final accent = Theme.of(context).colorScheme.primary;
    return _SurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.watch_outlined, size: 18, color: accent),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  l10n.text('healthTitle'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              TextButton.icon(
                onPressed: syncing ? null : onSync,
                icon: syncing
                    ? SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: accent,
                        ),
                      )
                    : const Icon(Icons.sync_rounded, size: 17),
                label: Text(
                  l10n.text(
                    snapshot.syncedAt != null ? 'healthSync' : 'healthConnect',
                  ),
                ),
              ),
            ],
          ),
          if (snapshot.hasData) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 23,
              runSpacing: 12,
              children: [
                _HealthMetric(
                  icon: Icons.directions_walk_rounded,
                  value: snapshot.steps.toString(),
                  label: l10n.text('healthSteps'),
                ),
                _HealthMetric(
                  icon: Icons.timer_outlined,
                  value: '${snapshot.activeMinutes}',
                  label: l10n.text('healthActiveMinutes'),
                ),
                _HealthMetric(
                  icon: Icons.favorite_border_rounded,
                  value: snapshot.latestHeartRateBpm == null
                      ? '—'
                      : '${snapshot.latestHeartRateBpm}',
                  label: l10n.text('healthHeartRate'),
                ),
              ],
            ),
            if (recoveryCalories > 0) ...[
              const SizedBox(height: 12),
              Text(
                l10n
                    .text('healthRecovery')
                    .replaceFirst('{calories}', '$recoveryCalories'),
                style: TextStyle(
                  color: accent,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (snapshot.sleepDurationMinutes > 0 ||
                snapshot.sleepQualityIndex != null) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 18,
                runSpacing: 8,
                children: [
                  if (snapshot.sleepDurationMinutes > 0)
                    _HealthMetric(
                      icon: Icons.nights_stay_outlined,
                      value:
                          '${snapshot.sleepDurationMinutes ~/ 60}h '
                          '${snapshot.sleepDurationMinutes.remainder(60)}m',
                      label: l10n.text('healthSleep'),
                    ),
                  if (snapshot.sleepQualityIndex != null)
                    _HealthMetric(
                      icon: Icons.bedtime_outlined,
                      value: '${snapshot.sleepQualityIndex}/100',
                      label: l10n.text('healthSleepQuality'),
                    ),
                ],
              ),
            ],
          ] else
            Padding(
              padding: const EdgeInsetsDirectional.only(
                start: 27,
                end: 4,
                bottom: 2,
              ),
              child: Text(
                l10n.text(
                  snapshot.syncedAt != null
                      ? 'healthNoActivity'
                      : 'healthNoData',
                ),
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }
}

class _HealthMetric extends StatelessWidget {
  const _HealthMetric({
    required this.icon,
    required this.value,
    required this.label,
  });
  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 17, color: AppColors.muted),
      const SizedBox(width: 7),
      Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(width: 5),
      Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 11)),
    ],
  );
}

class _CalorieCard extends StatelessWidget {
  const _CalorieCard({
    required this.target,
    required this.consumed,
    required this.remaining,
    required this.progress,
  });

  final int target;
  final int consumed;
  final int remaining;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final accent = Theme.of(context).colorScheme.primary;
    final isOver = consumed > target;
    final width = MediaQuery.sizeOf(context).width;
    final ringSize = width < 340 ? 104.0 : (width < 400 ? 128.0 : 154.0);
    final gap = width < 340 ? 10.0 : (width < 400 ? 14.0 : 20.0);
    return _SurfaceCard(
      padding: const EdgeInsets.all(21),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardEyebrow(
            icon: Icons.local_fire_department_outlined,
            label: l10n.text('calories'),
          ),
          const SizedBox(height: 17),
          Row(
            children: [
              SizedBox(
                width: ringSize,
                height: ringSize,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 10,
                        strokeCap: StrokeCap.round,
                        backgroundColor: AppColors.surfaceRaised,
                        valueColor: AlwaysStoppedAnimation(accent),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${isOver ? consumed - target : remaining}',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.text(isOver ? 'over' : 'remaining'),
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(width: gap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$consumed',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      '${l10n.text('kcalUnit')} ${l10n.text('eaten')}',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 15),
                    const Divider(height: 1, color: AppColors.line),
                    const SizedBox(height: 13),
                    Text(
                      '$target ${l10n.text('kcalUnit')}',
                      style: TextStyle(
                        color: accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.text('dailyTarget'),
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MacroCard extends StatelessWidget {
  const _MacroCard({required this.targets, required this.intake});
  final NutritionTargets targets;
  final NutritionIntake intake;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final accent = Theme.of(context).colorScheme.primary;
    return _SurfaceCard(
      padding: const EdgeInsets.all(21),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardEyebrow(
            icon: Icons.donut_small_rounded,
            label: l10n.text('macros'),
          ),
          const SizedBox(height: 20),
          _MacroMeter(
            label: l10n.text('protein'),
            consumed: intake.proteinGrams,
            target: targets.proteinGrams,
            color: accent,
          ),
          const SizedBox(height: 19),
          _MacroMeter(
            label: l10n.text('carbs'),
            consumed: intake.carbohydrateGrams,
            target: targets.carbohydrateGrams,
            color: AppColors.teal,
          ),
          const SizedBox(height: 19),
          _MacroMeter(
            label: l10n.text('fat'),
            consumed: intake.fatGrams,
            target: targets.fatGrams,
            color: const Color(0xFF87868F),
          ),
        ],
      ),
    );
  }
}

class _MicroCard extends StatelessWidget {
  const _MicroCard({required this.targets, required this.intake});
  final NutritionTargets targets;
  final NutritionIntake intake;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final accent = Theme.of(context).colorScheme.primary;
    return _SurfaceCard(
      padding: const EdgeInsets.all(19),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardEyebrow(icon: Icons.grain_rounded, label: l10n.text('micros')),
          const SizedBox(height: 5),
          Text(
            l10n.text('microHint'),
            style: const TextStyle(color: AppColors.muted, fontSize: 11),
          ),
          const SizedBox(height: 15),
          Wrap(
            spacing: 18,
            runSpacing: 12,
            children: [
              _MicroValue(
                label: l10n.text('sodium'),
                value: intake.sodiumMg,
                target: targets.sodiumMg,
                unit: l10n.text('milligramUnit'),
                color: accent,
              ),
              _MicroValue(
                label: l10n.text('potassium'),
                value: intake.potassiumMg,
                target: targets.potassiumMg,
                unit: l10n.text('milligramUnit'),
                color: accent,
              ),
              _MicroValue(
                label: l10n.text('sugar'),
                value: intake.sugarGrams,
                target: targets.sugarGrams,
                unit: l10n.text('gramUnit'),
                color: accent,
              ),
              _MicroValue(
                label: l10n.text('fiber'),
                value: intake.fiberGrams,
                target: targets.fiberGrams,
                unit: l10n.text('gramUnit'),
                color: accent,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MicroValue extends StatelessWidget {
  const _MicroValue({
    required this.label,
    required this.value,
    required this.target,
    required this.unit,
    required this.color,
  });
  final String label;
  final int value;
  final int target;
  final String unit;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 150,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.muted, fontSize: 12),
        ),
        const SizedBox(height: 3),
        Text(
          '$value / $target $unit',
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: target <= 0
                ? 0
                : (value / target).clamp(0.0, 1.0).toDouble(),
            minHeight: 4,
            backgroundColor: AppColors.surfaceRaised,
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    ),
  );
}

class _MacroMeter extends StatelessWidget {
  const _MacroMeter({
    required this.label,
    required this.consumed,
    required this.target,
    required this.color,
  });
  final String label;
  final int consumed;
  final int target;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final value = target <= 0
        ? 0.0
        : (consumed / target).clamp(0.0, 1.0).toDouble();
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            Text(
              '$consumed / $target ${l10n.text('gramUnit')}',
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: value,
            minHeight: 7,
            backgroundColor: AppColors.surfaceRaised,
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    );
  }
}

class _CatalogGroup extends StatelessWidget {
  const _CatalogGroup({
    required this.title,
    required this.foods,
    required this.onLog,
  });
  final String title;
  final List<_FoodPreset> foods;
  final ValueChanged<MealNutrition> onLog;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _SurfaceCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final food in foods)
                ActionChip(
                  onPressed: () => onLog(food.meal(l10n.text(food.nameKey))),
                  avatar: Icon(
                    Icons.add_rounded,
                    size: 16,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  label: Text(
                    '${l10n.text(food.nameKey)} · ${food.calories} ${l10n.text('kcalUnit')}',
                  ),
                  backgroundColor: AppColors.surfaceRaised,
                  side: const BorderSide(color: AppColors.line),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.title,
    required this.detail,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surface,
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        constraints: const BoxConstraints(minHeight: 108),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary, size: 20),
            const SizedBox(height: 10),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 3),
            Text(
              detail,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.muted, fontSize: 11),
            ),
          ],
        ),
      ),
    ),
  );
}

class _RecentMealCard extends StatelessWidget {
  const _RecentMealCard({required this.meal});
  final MealNutrition meal;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _SurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.surfaceRaised,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              Icons.restaurant_outlined,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  meal.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  'P ${meal.proteinGrams}g  ·  C ${meal.carbohydrateGrams}g  ·  F ${meal.fatGrams}g',
                  style: const TextStyle(color: AppColors.muted, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${meal.calories} ${l10n.text('kcalUnit')}',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _FoodEntryDialog extends StatefulWidget {
  const _FoodEntryDialog();
  @override
  State<_FoodEntryDialog> createState() => _FoodEntryDialogState();
}

class _FoodEntryDialogState extends State<_FoodEntryDialog> {
  final _formKey = GlobalKey<FormState>();
  final _description = TextEditingController();
  final _name = TextEditingController();
  final _calories = TextEditingController();
  final _protein = TextEditingController();
  final _carbs = TextEditingController();
  final _fat = TextEditingController();
  final SpeechToText _speech = SpeechToText();
  ParsedMeal? _parsedMeal;
  MealCategory _category = MealCategory.snack;
  bool _listening = false;
  String? _parseError;

  @override
  void dispose() {
    _description.dispose();
    _name.dispose();
    _calories.dispose();
    _protein.dispose();
    _carbs.dispose();
    _fat.dispose();
    _speech.stop();
    super.dispose();
  }

  void _parseDescription() {
    final l10n = AppLocalizations.of(context);
    final parsed = MealTextParser.parse(
      _description.text,
      languageCode: l10n.locale.languageCode,
    );
    if (parsed == null) {
      setState(() {
        _parsedMeal = null;
        _parseError = l10n.text('mealParseError');
      });
      return;
    }
    setState(() {
      _parsedMeal = parsed;
      _parseError = null;
      _name.text = parsed.meal.name;
      _calories.text = '${parsed.meal.calories}';
      _protein.text = '${parsed.meal.proteinGrams}';
      _carbs.text = '${parsed.meal.carbohydrateGrams}';
      _fat.text = '${parsed.meal.fatGrams}';
    });
  }

  Future<void> _toggleMealDictation() async {
    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }
    try {
      final l10n = AppLocalizations.of(context);
      final available = await _speech.initialize(
        onStatus: (status) {
          if (mounted && status != 'listening') {
            setState(() => _listening = false);
          }
        },
      );
      if (!available || !mounted) {
        setState(() => _parseError = l10n.text('voiceUnavailable'));
        return;
      }
      final localeId = switch (l10n.locale.languageCode) {
        'ar' => 'ar_SA',
        'nl' => 'nl_NL',
        'de' => 'de_DE',
        'fr' => 'fr_FR',
        'es' => 'es_ES',
        _ => 'en_US',
      };
      setState(() {
        _listening = true;
        _parseError = null;
      });
      await _speech.listen(
        listenOptions: SpeechListenOptions(
          localeId: localeId,
          listenMode: ListenMode.dictation,
          partialResults: true,
          cancelOnError: true,
        ),
        onResult: (result) {
          if (!mounted) return;
          _description.text = String.fromCharCodes(
            result.recognizedWords.runes
                .where(
                  (rune) => rune == 9 || rune == 10 || rune == 13 || rune >= 32,
                )
                .take(500),
          );
          if (result.finalResult) {
            setState(() => _listening = false);
            _parseDescription();
          } else {
            setState(() {});
          }
        },
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          _listening = false;
          _parseError = AppLocalizations.of(context).text('voiceUnavailable');
        });
      }
    }
  }

  String? _validateNumber(
    String? raw, {
    required int max,
    bool positive = false,
  }) {
    final number = int.tryParse((raw ?? '').trim());
    if (number == null || number < (positive ? 1 : 0) || number > max) {
      return AppLocalizations.of(context).text('invalidMeal');
    }
    return null;
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    try {
      final name = _name.text.trim();
      if (name.isEmpty ||
          name.length > 80 ||
          name.runes.any((rune) => rune < 32 || rune == 127)) {
        return;
      }
      Navigator.of(context).pop(
        MealLogEntry(
          meal: MealNutrition(
            name: name,
            calories: int.parse(_calories.text.trim()),
            proteinGrams: int.parse(_protein.text.trim()),
            carbohydrateGrams: int.parse(_carbs.text.trim()),
            fatGrams: int.parse(_fat.text.trim()),
          ),
          category: _category,
          loggedAt: DateTime.now(),
        ),
      );
    } on FormatException {
      // Keep invalid form input local and leave the dialog open.
    } catch (_) {
      // Invalid values never mutate the nutrition state.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text(l10n.text('logMeal')),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _description,
                  maxLength: 500,
                  maxLines: 2,
                  inputFormatters: [
                    LengthLimitingTextInputFormatter(500),
                    FilteringTextInputFormatter.deny(
                      RegExp(r'[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F]'),
                    ),
                  ],
                  decoration: InputDecoration(
                    labelText: l10n.text('mealDescription'),
                    hintText: l10n.text('mealDescriptionHint'),
                    suffixIcon: IconButton(
                      tooltip: l10n.text(
                        _listening ? 'stopVoice' : 'dictateMeal',
                      ),
                      onPressed: _toggleMealDictation,
                      icon: Icon(
                        _listening ? Icons.mic_rounded : Icons.mic_none_rounded,
                        color: _listening
                            ? Theme.of(context).colorScheme.primary
                            : null,
                      ),
                    ),
                  ),
                  onChanged: (_) => setState(() {
                    _parsedMeal = null;
                    _parseError = null;
                  }),
                ),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton.icon(
                    onPressed: _parseDescription,
                    icon: const Icon(Icons.auto_awesome_rounded, size: 17),
                    label: Text(l10n.text('parseMeal')),
                  ),
                ),
                if (_parseError != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        _parseError!,
                        style: const TextStyle(
                          color: AppColors.coral,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                if (_parsedMeal != null) ...[
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _parsedMeal!.ingredients
                          .map(
                            (ingredient) => Chip(
                              label: Text(ingredient.localizedString(l10n)),
                              visualDensity: VisualDensity.compact,
                            ),
                          )
                          .toList(),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                Autocomplete<_FoodPreset>(
                  displayStringForOption: (preset) => l10n.text(preset.nameKey),
                  optionsBuilder: (value) {
                    final query = value.text.trim().toLowerCase();
                    if (query.isEmpty) return const Iterable<_FoodPreset>.empty();
                    return _foodCatalog.where((preset) =>
                        l10n.text(preset.nameKey).toLowerCase().contains(query));
                  },
                  onSelected: (preset) {
                    final meal = preset.meal(l10n.text(preset.nameKey));
                    setState(() {
                      _name.text = meal.name;
                      _calories.text = '${meal.calories}';
                      _protein.text = '${meal.proteinGrams}';
                      _carbs.text = '${meal.carbohydrateGrams}';
                      _fat.text = '${meal.fatGrams}';
                    });
                  },
                  fieldViewBuilder: (context, controller, focusNode, onSubmitted) =>
                      TextFormField(
                        controller: controller,
                        focusNode: focusNode,
                        maxLength: 80,
                        inputFormatters: [
                          LengthLimitingTextInputFormatter(80),
                          FilteringTextInputFormatter.deny(
                            RegExp(r'[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F]'),
                          ),
                        ],
                        onChanged: (value) => _name.text = value,
                        onFieldSubmitted: (_) => onSubmitted(),
                        decoration: InputDecoration(labelText: l10n.text('mealName')),
                        validator: (value) {
                          final name = (value ?? '').trim();
                          if (name.isEmpty ||
                              name.length > 80 ||
                              name.runes.any((rune) => rune < 32 || rune == 127)) {
                            return l10n.text('invalidMeal');
                          }
                          return null;
                        },
                      ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<MealCategory>(
                  initialValue: _category,
                  decoration: InputDecoration(
                    labelText: _mealUiLabel(context, 'Meal type', 'Maaltijdtype', 'نوع الوجبة'),
                  ),
                  items: [
                    for (final category in MealCategory.values)
                      DropdownMenuItem(
                        value: category,
                        child: Text(_mealCategoryLabel(context, category)),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _category = value);
                  },
                ),
                const SizedBox(height: 8),
                _numberField(
                  _calories,
                  l10n.text('calorieInput'),
                  max: 5000,
                  positive: true,
                ),
                Row(
                  children: [
                    Expanded(
                      child: _numberField(
                        _protein,
                        l10n.text('proteinInput'),
                        max: 1000,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: _numberField(
                        _carbs,
                        l10n.text('carbInput'),
                        max: 1000,
                      ),
                    ),
                  ],
                ),
                _numberField(_fat, l10n.text('fatInput'), max: 1000),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.text('cancel')),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.text('addMeal'))),
      ],
    );
  }

  Widget _numberField(
    TextEditingController controller,
    String label, {
    required int max,
    bool positive = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TextFormField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(labelText: label),
      validator: (value) =>
          _validateNumber(value, max: max, positive: positive),
    ),
  );
}

class _CardEyebrow extends StatelessWidget {
  const _CardEyebrow({required this.icon, required this.label});
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 17, color: Theme.of(context).colorScheme.primary),
      const SizedBox(width: 8),
      Text(
        label,
        style: const TextStyle(
          color: AppColors.muted,
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.9,
        ),
      ),
    ],
  );
}

class _SurfaceCard extends StatelessWidget {
  const _SurfaceCard({required this.child, this.padding = EdgeInsets.zero});
  final Widget child;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(19),
      border: Border.all(color: AppColors.line),
    ),
    child: child,
  );
}

enum _FoodRegion { middleEastern, everyday }

class _FoodPreset {
  const _FoodPreset(
    this.nameKey,
    this.region,
    this.calories,
    this.protein,
    this.carbs,
    this.fat,
    this.sodium,
    this.potassium,
    this.sugar,
    this.fiber,
  );
  final String nameKey;
  final _FoodRegion region;
  final int calories, protein, carbs, fat, sodium, potassium, sugar, fiber;
  MealNutrition meal(String localizedName) => MealNutrition(
    name: localizedName,
    calories: calories,
    proteinGrams: protein,
    carbohydrateGrams: carbs,
    fatGrams: fat,
    sodiumMg: sodium,
    potassiumMg: potassium,
    sugarGrams: sugar,
    fiberGrams: fiber,
  );
}

const _foodCatalog = <_FoodPreset>[
  _FoodPreset(
    'dishKabsa',
    _FoodRegion.middleEastern,
    690,
    43,
    80,
    21,
    1200,
    810,
    8,
    5,
  ),
  _FoodPreset(
    'dishShawarma',
    _FoodRegion.middleEastern,
    560,
    38,
    49,
    22,
    1100,
    680,
    5,
    4,
  ),
  _FoodPreset(
    'dishFalafel',
    _FoodRegion.middleEastern,
    520,
    19,
    63,
    22,
    880,
    620,
    6,
    10,
  ),
  _FoodPreset(
    'dishMandi',
    _FoodRegion.middleEastern,
    710,
    44,
    85,
    20,
    980,
    760,
    4,
    4,
  ),
  _FoodPreset(
    'dishChickenRice',
    _FoodRegion.everyday,
    610,
    45,
    78,
    12,
    710,
    750,
    3,
    3,
  ),
  _FoodPreset(
    'dishAvocadoToast',
    _FoodRegion.everyday,
    430,
    14,
    48,
    21,
    650,
    520,
    4,
    10,
  ),
  _FoodPreset(
    'dishSalmonPotato',
    _FoodRegion.everyday,
    580,
    42,
    48,
    22,
    620,
    1150,
    5,
    6,
  ),
  _FoodPreset(
    'dishGreekYogurt',
    _FoodRegion.everyday,
    330,
    24,
    41,
    8,
    100,
    520,
    18,
    5,
  ),
];
