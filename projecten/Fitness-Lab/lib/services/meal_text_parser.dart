import '../models/nutrition_targets.dart';
import '../app_localizations.dart';

class ParsedIngredient {
  const ParsedIngredient(this.name, this.amount, this.unit);
  final String name;
  final double amount;
  final String unit;

  String localizedString(AppLocalizations l10n) {
    final singular = amount == 1;
    final unitLabel = switch (unit) {
      'scoop' => l10n.text(singular ? 'mealUnitScoopOne' : 'mealUnitScoop'),
      'piece' => l10n.text(singular ? 'mealUnitPieceOne' : 'mealUnitPiece'),
      'slice' => l10n.text(singular ? 'mealUnitSliceOne' : 'mealUnitSlice'),
      _ => unit,
    };
    return '${_formatIngredientAmount(amount)} $unitLabel $name';
  }
}

class ParsedMeal {
  const ParsedMeal({required this.meal, required this.ingredients});
  final MealNutrition meal;
  final List<ParsedIngredient> ingredients;
}

/// Offline, deterministic parser for a curated set of common ingredients.
/// Unknown foods are never guessed; the user can still enter macros manually.
abstract final class MealTextParser {
  static ParsedMeal? parse(String description, {String languageCode = 'en'}) {
    final originalInput = description.trim();
    final input = _normalizeDigits(originalInput);
    if (input.isEmpty || input.length > 500) return null;
    var calories = 0.0;
    var protein = 0.0;
    var carbs = 0.0;
    var fat = 0.0;
    final ingredients = <ParsedIngredient>[];

    for (final food in _foods) {
      final match = _findFood(input, food.aliases);
      if (match == null) continue;
      final prefix = input.substring(0, match.start);
      final quantity = _quantityBefore(prefix, food.unit);
      final ratio = quantity.amount / food.standardAmount;
      if (!ratio.isFinite || ratio <= 0 || ratio > 100) continue;
      calories += food.calories * ratio;
      protein += food.protein * ratio;
      carbs += food.carbs * ratio;
      fat += food.fat * ratio;
      ingredients.add(
        ParsedIngredient(
          food.name(languageCode),
          quantity.amount,
          quantity.unit,
        ),
      );
    }

    if (ingredients.isEmpty ||
        ![calories, protein, carbs, fat].every((value) => value.isFinite)) {
      return null;
    }
    final meal = MealNutrition(
      name: originalInput.length <= 80
          ? originalInput
          : '${originalInput.substring(0, 77)}…',
      calories: calories.round().clamp(1, 5000),
      proteinGrams: protein.round().clamp(0, 1000),
      carbohydrateGrams: carbs.round().clamp(0, 1000),
      fatGrams: fat.round().clamp(0, 1000),
    );
    return ParsedMeal(meal: meal, ingredients: List.unmodifiable(ingredients));
  }

  static _FoodMatch? _findFood(String input, List<String> aliases) {
    final sorted = [...aliases]..sort((a, b) => b.length.compareTo(a.length));
    for (final alias in sorted) {
      final index = input.toLowerCase().indexOf(alias.toLowerCase());
      if (index >= 0) return _FoodMatch(index, index + alias.length);
    }
    return null;
  }

  static _Quantity _quantityBefore(String prefix, String defaultUnit) {
    final match = RegExp(
      r'(\d+(?:[.,]\d+)?)\s*(scoops?|scheppen?|messlöffel|doses?|cacitos?|g|grams?|grammes?|gramm|gr|ml|millilit(?:er|re)s?|cups?|bananas?|eggs?|slices?)?\s*(?:of|van|de|mit|avec|con)?\s*$',
      caseSensitive: false,
    ).firstMatch(prefix);
    if (match == null) return _Quantity(1, defaultUnit);
    final amount = double.tryParse(match.group(1)!.replaceAll(',', '.'));
    if (amount == null || !amount.isFinite || amount <= 0 || amount > 1000) {
      return _Quantity(1, defaultUnit);
    }
    final rawUnit = (match.group(2) ?? defaultUnit).toLowerCase();
    final unit = switch (rawUnit) {
      'scoop' ||
      'scoops' ||
      'schep' ||
      'scheppen' ||
      'messlöffel' ||
      'dose' ||
      'doses' ||
      'cacito' ||
      'cacitos' => 'scoop',
      'g' ||
      'gram' ||
      'grams' ||
      'gramme' ||
      'grammes' ||
      'gramm' ||
      'gr' => 'g',
      'ml' ||
      'milliliter' ||
      'milliliters' ||
      'millilitre' ||
      'millilitres' => 'ml',
      'cup' || 'cups' => 'cup',
      'banana' || 'bananas' => 'piece',
      'egg' || 'eggs' => 'piece',
      'slice' || 'slices' => 'slice',
      _ => rawUnit,
    };
    final normalizedAmount = unit == 'cup' ? amount * 240 : amount;
    final normalizedUnit = unit == 'cup' ? 'ml' : unit;
    return _Quantity(normalizedAmount, normalizedUnit);
  }

  static const _foods = <_FoodDefinition>[
    _FoodDefinition(
      aliases: [
        'whey protein',
        'protein powder',
        'whey',
        'eiwitpoeder',
        'whey proteïne',
        'molkenprotein',
        'eiweißpulver',
        'proteine de lactoserum',
        'poudre de proteine',
        'proteina de suero',
        'proteina en polvo',
        'بروتين مصل اللبن',
      ],
      nameEn: 'whey protein',
      nameNl: 'wei-eiwit',
      nameDe: 'Molkenprotein',
      nameFr: 'protéine de lactosérum',
      nameEs: 'proteína de suero',
      nameAr: 'بروتين مصل اللبن',
      unit: 'scoop',
      standardAmount: 1,
      calories: 120,
      protein: 24,
      carbs: 3,
      fat: 1.5,
    ),
    _FoodDefinition(
      aliases: [
        'rolled oats',
        'oatmeal',
        'oats',
        'havermout',
        'haferflocken',
        'flocons d’avoine',
        'flocons d avoine',
        'avena',
        'الشوفان',
      ],
      nameEn: 'oats',
      nameNl: 'havermout',
      nameDe: 'Haferflocken',
      nameFr: 'flocons d’avoine',
      nameEs: 'avena',
      nameAr: 'شوفان',
      unit: 'g',
      standardAmount: 40,
      calories: 152,
      protein: 5.2,
      carbs: 27.1,
      fat: 3,
    ),
    _FoodDefinition(
      aliases: [
        'banana',
        'bananas',
        'banaan',
        'banane',
        'bananes',
        'plátano',
        'platano',
        'plátanos',
        'platanos',
        'موزة',
        'موز',
      ],
      nameEn: 'banana',
      nameNl: 'banaan',
      nameDe: 'Banane',
      nameFr: 'banane',
      nameEs: 'plátano',
      nameAr: 'موز',
      unit: 'piece',
      standardAmount: 1,
      calories: 105,
      protein: 1.3,
      carbs: 27,
      fat: 0.4,
    ),
    _FoodDefinition(
      aliases: [
        'whole milk',
        'milk',
        'volle melk',
        'melk',
        'milch',
        'lait',
        'leche',
        'حليب كامل',
        'حليب',
      ],
      nameEn: 'milk',
      nameNl: 'melk',
      nameDe: 'Milch',
      nameFr: 'lait',
      nameEs: 'leche',
      nameAr: 'حليب',
      unit: 'ml',
      standardAmount: 250,
      calories: 153,
      protein: 8,
      carbs: 12,
      fat: 8.3,
    ),
    _FoodDefinition(
      aliases: [
        'greek yogurt',
        'yoghurt',
        'yogurt',
        'griekse yoghurt',
        'griechischer joghurt',
        'yaourt grec',
        'yogur griego',
        'زبادي يوناني',
      ],
      nameEn: 'Greek yogurt',
      nameNl: 'Griekse yoghurt',
      nameDe: 'griechischer Joghurt',
      nameFr: 'yaourt grec',
      nameEs: 'yogur griego',
      nameAr: 'زبادي يوناني',
      unit: 'g',
      standardAmount: 170,
      calories: 100,
      protein: 17,
      carbs: 6,
      fat: 0.7,
    ),
    _FoodDefinition(
      aliases: [
        'peanut butter',
        'pindakaas',
        'erdnussbutter',
        'beurre de cacahuete',
        'beurre de cacahuète',
        'mantequilla de cacahuete',
        'mantequilla de cacahuete',
        'زبدة الفول السوداني',
      ],
      nameEn: 'peanut butter',
      nameNl: 'pindakaas',
      nameDe: 'Erdnussbutter',
      nameFr: 'beurre de cacahuète',
      nameEs: 'mantequilla de cacahuete',
      nameAr: 'زبدة الفول السوداني',
      unit: 'g',
      standardAmount: 16,
      calories: 95,
      protein: 3.6,
      carbs: 3.2,
      fat: 8,
    ),
    _FoodDefinition(
      aliases: [
        'egg',
        'eggs',
        'ei',
        'eieren',
        'ei',
        'eier',
        'oeuf',
        'œuf',
        'œufs',
        'huevo',
        'huevos',
        'بيض',
      ],
      nameEn: 'egg',
      nameNl: 'ei',
      nameDe: 'Ei',
      nameFr: 'œuf',
      nameEs: 'huevo',
      nameAr: 'بيض',
      unit: 'piece',
      standardAmount: 1,
      calories: 72,
      protein: 6.3,
      carbs: 0.4,
      fat: 4.8,
    ),
    _FoodDefinition(
      aliases: [
        'strawberries',
        'strawberry',
        'aardbeien',
        'aardbei',
        'erdbeeren',
        'fraise',
        'fraises',
        'fresas',
        'فراولة',
      ],
      nameEn: 'strawberries',
      nameNl: 'aardbeien',
      nameDe: 'Erdbeeren',
      nameFr: 'fraises',
      nameEs: 'fresas',
      nameAr: 'فراولة',
      unit: 'g',
      standardAmount: 100,
      calories: 32,
      protein: 0.7,
      carbs: 7.7,
      fat: 0.3,
    ),
  ];
}

class _FoodDefinition {
  const _FoodDefinition({
    required this.aliases,
    required this.nameEn,
    required this.nameNl,
    required this.nameDe,
    required this.nameFr,
    required this.nameEs,
    required this.nameAr,
    required this.unit,
    required this.standardAmount,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
  });
  final List<String> aliases;
  final String nameEn;
  final String nameNl;
  final String nameDe;
  final String nameFr;
  final String nameEs;
  final String nameAr;
  final String unit;
  final double standardAmount;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;

  String name(String languageCode) => switch (languageCode) {
    'nl' => nameNl,
    'de' => nameDe,
    'fr' => nameFr,
    'es' => nameEs,
    'ar' => nameAr,
    _ => nameEn,
  };
}

class _FoodMatch {
  const _FoodMatch(this.start, this.end);
  final int start;
  final int end;
}

class _Quantity {
  const _Quantity(this.amount, this.unit);
  final double amount;
  final String unit;
}

String _formatIngredientAmount(double value) => value == value.roundToDouble()
    ? value.toInt().toString()
    : value.toStringAsFixed(1);

String _normalizeDigits(String value) => value
    .replaceAllMapped(RegExp('[٠-٩۰-۹]'), (match) {
      final code = match.group(0)!.codeUnitAt(0);
      final base = code >= 0x06F0 ? 0x06F0 : 0x0660;
      return String.fromCharCode(0x30 + code - base);
    })
    .replaceAll('٫', '.')
    .replaceAll('٬', '');
