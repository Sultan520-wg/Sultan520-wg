class NutritionTargets {
  const NutritionTargets({
    required this.calories,
    required this.proteinGrams,
    required this.carbohydrateGrams,
    required this.fatGrams,
    this.sodiumMg = 2300,
    this.potassiumMg = 3500,
    this.sugarGrams = 50,
    this.fiberGrams = 28,
  });

  final int calories;
  final int proteinGrams;
  final int carbohydrateGrams;
  final int fatGrams;
  final int sodiumMg;
  final int potassiumMg;
  final int sugarGrams;
  final int fiberGrams;
}

class NutritionIntake {
  const NutritionIntake({
    this.calories = 0,
    this.proteinGrams = 0,
    this.carbohydrateGrams = 0,
    this.fatGrams = 0,
    this.sodiumMg = 0,
    this.potassiumMg = 0,
    this.sugarGrams = 0,
    this.fiberGrams = 0,
  });

  final int calories;
  final int proteinGrams;
  final int carbohydrateGrams;
  final int fatGrams;
  final int sodiumMg;
  final int potassiumMg;
  final int sugarGrams;
  final int fiberGrams;

  Map<String, Object> toJson() => {
        'calories': calories,
        'proteinGrams': proteinGrams,
        'carbohydrateGrams': carbohydrateGrams,
        'fatGrams': fatGrams,
        'sodiumMg': sodiumMg,
        'potassiumMg': potassiumMg,
        'sugarGrams': sugarGrams,
        'fiberGrams': fiberGrams,
      };

  factory NutritionIntake.fromJson(Object? raw) {
    if (raw is! Map) return const NutritionIntake();
    int value(String key, int max) {
      final item = raw[key];
      return item is num && item.isFinite && item >= 0 && item <= max
          ? item.round()
          : 0;
    }

    return NutritionIntake(
      calories: value('calories', 200000),
      proteinGrams: value('proteinGrams', 50000),
      carbohydrateGrams: value('carbohydrateGrams', 50000),
      fatGrams: value('fatGrams', 50000),
      sodiumMg: value('sodiumMg', 500000),
      potassiumMg: value('potassiumMg', 500000),
      sugarGrams: value('sugarGrams', 50000),
      fiberGrams: value('fiberGrams', 50000),
    );
  }

  NutritionIntake operator +(MealNutrition meal) => NutritionIntake(
        calories: calories + meal.calories,
        proteinGrams: proteinGrams + meal.proteinGrams,
        carbohydrateGrams: carbohydrateGrams + meal.carbohydrateGrams,
        fatGrams: fatGrams + meal.fatGrams,
        sodiumMg: sodiumMg + meal.sodiumMg,
        potassiumMg: potassiumMg + meal.potassiumMg,
        sugarGrams: sugarGrams + meal.sugarGrams,
        fiberGrams: fiberGrams + meal.fiberGrams,
      );
}

class MealNutrition {
  const MealNutrition({
    required this.name,
    required this.calories,
    required this.proteinGrams,
    required this.carbohydrateGrams,
    required this.fatGrams,
    this.sodiumMg = 0,
    this.potassiumMg = 0,
    this.sugarGrams = 0,
    this.fiberGrams = 0,
  });

  final String name;
  final int calories;
  final int proteinGrams;
  final int carbohydrateGrams;
  final int fatGrams;
  final int sodiumMg;
  final int potassiumMg;
  final int sugarGrams;
  final int fiberGrams;

  factory MealNutrition.fromJson(Map<String, dynamic> json) {
    final name = json['name'];
    if (name is! String || name.trim().isEmpty || name.trim().length > 80) {
      throw const FormatException('Invalid meal name.');
    }
    final meal = MealNutrition(
      name: name.trim(),
      calories: _readValue(json, const ['calories', 'kcal'], 1, 5000),
      proteinGrams:
          _readValue(json, const ['proteinGrams', 'protein'], 0, 1000),
      carbohydrateGrams: _readValue(
          json, const ['carbohydrateGrams', 'carbohydrates'], 0, 1000),
      fatGrams: _readValue(json, const ['fatGrams', 'fat'], 0, 1000),
      sodiumMg: _readValue(json, const ['sodiumMg', 'sodium'], 0, 10000,
          optional: true),
      potassiumMg: _readValue(
          json, const ['potassiumMg', 'potassium'], 0, 15000,
          optional: true),
      sugarGrams: _readValue(json, const ['sugarGrams', 'sugar'], 0, 1000,
          optional: true),
      fiberGrams: _readValue(json, const ['fiberGrams', 'fiber'], 0, 1000,
          optional: true),
    );
    return meal;
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'kcal': calories,
        'protein': proteinGrams,
        'carbohydrates': carbohydrateGrams,
        'fat': fatGrams,
        'sodiumMg': sodiumMg,
        'potassiumMg': potassiumMg,
        'sugarGrams': sugarGrams,
        'fiberGrams': fiberGrams,
      };
}

int _readValue(
  Map<String, dynamic> json,
  List<String> keys,
  int minimum,
  int maximum, {
  bool optional = false,
}) {
  Object? raw;
  for (final key in keys) {
    if (json.containsKey(key)) {
      raw = json[key];
      break;
    }
  }
  if (raw == null && optional) return 0;
  if (raw is! num || !raw.isFinite || raw < minimum || raw > maximum) {
    throw const FormatException('Invalid meal nutrition value.');
  }
  return raw.round();
}
