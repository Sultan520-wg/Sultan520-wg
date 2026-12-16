import 'package:image_picker/image_picker.dart';

import '../models/nutrition_targets.dart';

class MealAnalyzer {
  const MealAnalyzer();

  Future<MealNutrition> analyzeMeal(XFile image) async {
    if (await image.length() <= 0) {
      throw StateError(
          'De geselecteerde maaltijdafbeelding bestaat niet meer.');
    }
    await Future<void>.delayed(const Duration(seconds: 2));

    const simulatedResponse = <String, dynamic>{
      'name': 'Buddha bowl met kip',
      'kcal': 540,
      'protein': 38,
      'carbohydrates': 62,
      'fat': 16,
    };
    return MealNutrition.fromJson(simulatedResponse);
  }
}
