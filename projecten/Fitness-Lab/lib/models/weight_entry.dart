import 'package:flutter/foundation.dart';

@immutable
class WeightEntry {
  const WeightEntry({required this.date, required this.weightKg});

  final DateTime date;
  final double weightKg;

  Map<String, Object> toJson() => {
        'date': date.millisecondsSinceEpoch,
        'weightKg': weightKg,
      };

  static WeightEntry? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final date = raw['date'];
    final weight = raw['weightKg'];
    if (date is! int || date <= 0 || weight is! num || !weight.isFinite) {
      return null;
    }
    final kg = weight.toDouble();
    if (kg < 20 || kg > 400) return null;
    return WeightEntry(
      date: DateTime.fromMillisecondsSinceEpoch(date),
      weightKg: kg,
    );
  }
}
