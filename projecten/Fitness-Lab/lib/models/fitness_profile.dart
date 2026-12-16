enum FitnessGoal { loseWeight, gainWeight, maintain }

extension FitnessGoalLabel on FitnessGoal {
  String get label => switch (this) {
        FitnessGoal.loseWeight => 'Afvallen',
        FitnessGoal.gainWeight => 'Aankomen',
        FitnessGoal.maintain => 'Fit blijven',
      };

  String get description => switch (this) {
        FitnessGoal.loseWeight => 'Rustig vet verliezen',
        FitnessGoal.gainWeight => 'Kracht en massa opbouwen',
        FitnessGoal.maintain => 'In balans blijven',
      };
}

enum BiologicalSex { male, female }

extension BiologicalSexLabel on BiologicalSex {
  String get label => this == BiologicalSex.male ? 'Man' : 'Vrouw';
}

enum ActivityLevel { low, moderate, high }

extension ActivityLevelDetails on ActivityLevel {
  String get label => switch (this) {
        ActivityLevel.low => 'Laag',
        ActivityLevel.moderate => 'Gemiddeld',
        ActivityLevel.high => 'Hoog',
      };

  double get multiplier => switch (this) {
        ActivityLevel.low => 1.2,
        ActivityLevel.moderate => 1.55,
        ActivityLevel.high => 1.725,
      };
}

class FitnessProfile {
  const FitnessProfile({
    required this.goal,
    required this.sex,
    required this.weightKg,
    required this.heightCm,
    required this.age,
    required this.activityLevel,
  });

  final FitnessGoal goal;
  final BiologicalSex sex;
  final double weightKg;
  final double heightCm;
  final int age;
  final ActivityLevel activityLevel;

  Map<String, Object> toJson() => {
        'goal': goal.name,
        'sex': sex.name,
        'weightKg': weightKg,
        'heightCm': heightCm,
        'age': age,
        'activityLevel': activityLevel.name,
      };

  static FitnessProfile? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final goalName = raw['goal'];
    final sexName = raw['sex'];
    final activityName = raw['activityLevel'];
    final weight = raw['weightKg'];
    final height = raw['heightCm'];
    final age = raw['age'];
    final goal = FitnessGoal.values.where((value) => value.name == goalName);
    final sex = BiologicalSex.values.where((value) => value.name == sexName);
    final activity =
        ActivityLevel.values.where((value) => value.name == activityName);
    if (goal.isEmpty ||
        sex.isEmpty ||
        activity.isEmpty ||
        weight is! num ||
        !weight.isFinite ||
        height is! num ||
        !height.isFinite ||
        age is! num ||
        !age.isFinite) {
      return null;
    }
    final profile = FitnessProfile(
      goal: goal.first,
      sex: sex.first,
      weightKg: weight.toDouble(),
      heightCm: height.toDouble(),
      age: age.round(),
      activityLevel: activity.first,
    );
    if (profile.weightKg < 20 ||
        profile.weightKg > 400 ||
        profile.heightCm < 100 ||
        profile.heightCm > 250 ||
        profile.age < 13 ||
        profile.age > 120) {
      return null;
    }
    return profile;
  }
}
