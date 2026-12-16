import 'package:flutter/foundation.dart';

@immutable
class RadiologyReading {
  const RadiologyReading({
    required this.label,
    required this.originalAnswer,
    required this.observations,
    required this.possibleFindings,
    required this.notAssessable,
  });

  final String label;
  final String originalAnswer;
  final List<String> observations;
  final List<RadiologyFinding> possibleFindings;
  final List<String> notAssessable;

  static RadiologyReading? parse(Object? raw, {required String fallbackLabel}) {
    if (raw is! Map) return null;
    final label = _safeText(raw['label'], maximum: 80) ?? fallbackLabel;
    final original = _safeText(raw['originalAnswer'], maximum: 4000);
    if (original == null) return null;
    final observations = _readTextList(raw['observations'], maximumItems: 12);
    final limitations = _readTextList(raw['notAssessable'], maximumItems: 12);
    final findingsRaw = raw['possibleFindings'];
    final findings = <RadiologyFinding>[];
    if (findingsRaw is List) {
      for (final item in findingsRaw.take(12)) {
        if (item is! Map) continue;
        final text = _safeText(item['finding'], maximum: 300);
        final certainty = item['certainty'];
        if (text == null || certainty is! String) continue;
        if (!const {
          'possible',
          'likely',
          'high',
          'indeterminate',
        }.contains(certainty)) {
          continue;
        }
        findings.add(RadiologyFinding(text: text, certainty: certainty));
      }
    }
    return RadiologyReading(
      label: label,
      originalAnswer: original,
      observations: observations,
      possibleFindings: List.unmodifiable(findings),
      notAssessable: limitations,
    );
  }
}

@immutable
class RadiologyFinding {
  const RadiologyFinding({required this.text, required this.certainty});

  final String text;
  final String certainty;
}

@immutable
class RadiologyDifference {
  const RadiologyDifference({
    required this.modelLabel,
    required this.text,
    this.certainty,
  });

  final String modelLabel;
  final String text;
  final String? certainty;
}

@immutable
class CombinedReading {
  const CombinedReading({
    required this.sharedObservations,
    required this.sharedFindings,
    required this.differences,
    required this.notAssessable,
  });

  final List<String> sharedObservations;
  final List<RadiologyFinding> sharedFindings;
  final List<RadiologyDifference> differences;
  final List<String> notAssessable;

  static CombinedReading? parse(Object? raw) {
    if (raw is! Map) return null;
    final shared = _readTextList(raw['sharedObservations'], maximumItems: 20);
    final limitations = _readTextList(raw['notAssessable'], maximumItems: 20);
    final sharedFindings = <RadiologyFinding>[];
    final rawSharedFindings = raw['sharedFindings'];
    if (rawSharedFindings is List) {
      for (final item in rawSharedFindings.take(12)) {
        if (item is! Map) continue;
        final text = _safeText(item['text'], maximum: 400);
        final certainty = item['certainty'];
        if (text != null &&
            certainty is String &&
            const {
              'possible',
              'likely',
              'high',
              'indeterminate',
            }.contains(certainty)) {
          sharedFindings.add(
            RadiologyFinding(text: text, certainty: certainty),
          );
        }
      }
    }
    final differences = <RadiologyDifference>[];
    final rawDifferences = raw['differences'];
    if (rawDifferences is List) {
      for (final item in rawDifferences.take(24)) {
        if (item is! Map) continue;
        final model = _safeText(item['modelLabel'], maximum: 80);
        final text = _safeText(item['text'], maximum: 400);
        if (model != null && text != null) {
          final certainty = item['certainty'];
          differences.add(
            RadiologyDifference(
              modelLabel: model,
              text: text,
              certainty:
                  certainty is String &&
                      const {
                        'possible',
                        'likely',
                        'high',
                        'indeterminate',
                      }.contains(certainty)
                  ? certainty
                  : null,
            ),
          );
        }
      }
    }
    return CombinedReading(
      sharedObservations: shared,
      sharedFindings: List.unmodifiable(sharedFindings),
      differences: List.unmodifiable(differences),
      notAssessable: limitations,
    );
  }
}

@immutable
class LiveQuota {
  const LiveQuota({
    required this.configured,
    required this.used,
    required this.limit,
  });

  final bool configured;
  final int used;
  final int limit;

  int get remaining => (limit - used).clamp(0, 100000).toInt();

  factory LiveQuota.fromJson(Object? raw) {
    if (raw is! Map) {
      return const LiveQuota(configured: false, used: 0, limit: 0);
    }
    int number(Object? value) => value is num && value.isFinite
        ? value.round().clamp(0, 100000).toInt()
        : 0;
    return LiveQuota(
      configured: raw['configured'] == true,
      used: number(raw['used']),
      limit: number(raw['limit']),
    );
  }
}

@immutable
class LiveComparison {
  const LiveComparison({
    required this.modelA,
    required this.modelB,
    required this.combined,
    required this.quota,
  });

  final RadiologyReading? modelA;
  final RadiologyReading? modelB;
  final CombinedReading? combined;
  final LiveQuota quota;

  bool get isPartial => (modelA == null) != (modelB == null);
  bool get isComplete => modelA != null && modelB != null;

  factory LiveComparison.fromJson(Map<String, dynamic> json) {
    final quota = LiveQuota.fromJson(json['quota']);
    return LiveComparison(
      modelA: RadiologyReading.parse(json['modelA'], fallbackLabel: 'Model A'),
      modelB: RadiologyReading.parse(json['modelB'], fallbackLabel: 'Model B'),
      combined: CombinedReading.parse(json['combined']),
      quota: quota,
    );
  }
}

String? _safeText(Object? value, {required int maximum}) {
  if (value is! String) return null;
  final text = value.trim();
  if (text.isEmpty ||
      text.length > maximum ||
      text.runes.any((rune) => rune == 0 || rune == 127)) {
    return null;
  }
  return text;
}

List<String> _readTextList(Object? value, {required int maximumItems}) {
  if (value is! List) return const [];
  final output = <String>[];
  for (final item in value.take(maximumItems)) {
    final text = _safeText(item, maximum: 400);
    if (text != null) output.add(text);
  }
  return List.unmodifiable(output);
}
