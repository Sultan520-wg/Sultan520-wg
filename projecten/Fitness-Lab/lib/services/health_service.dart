import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:health/health.dart';
import 'package:permission_handler/permission_handler.dart';

/// Read-only health data bridge. On Android, Samsung Health publishes Galaxy
/// Watch records to Health Connect after the user enables that sync and grants
/// access here. On iOS this reads from HealthKit.
class HealthSnapshot {
  const HealthSnapshot({
    this.steps = 0,
    this.activeMinutes = 0,
    this.activeCalories = 0,
    this.latestHeartRateBpm,
    this.sleepDurationMinutes = 0,
    this.sleepQualityIndex,
    this.syncedAt,
  });

  final int steps;
  final int activeMinutes;
  final int activeCalories;
  final int? latestHeartRateBpm;

  /// Total asleep minutes from the most recent Health Connect sleep records.
  final int sleepDurationMinutes;

  /// A 0..100 value when the source publishes one in record metadata.
  /// Health Connect does not define a portable sleep score, so this remains
  /// null when Samsung Health or another source does not provide one.
  final int? sleepQualityIndex;
  final DateTime? syncedAt;

  SleepRecoveryState get sleepRecoveryState {
    if (sleepDurationMinutes <= 0 && sleepQualityIndex == null) {
      return SleepRecoveryState.unknown;
    }
    if ((sleepQualityIndex != null && sleepQualityIndex! < 50) ||
        (sleepDurationMinutes > 0 && sleepDurationMinutes < 360)) {
      return SleepRecoveryState.low;
    }
    if ((sleepQualityIndex != null && sleepQualityIndex! < 70) ||
        (sleepDurationMinutes > 0 && sleepDurationMinutes < 420)) {
      return SleepRecoveryState.moderate;
    }
    return SleepRecoveryState.ready;
  }

  /// Bounded dashboard fuel adjustment: under six hours adds 100 kcal, and
  /// six to seven hours adds 50 kcal. It never lowers the baseline target.
  int get recoveryCalories => switch (sleepRecoveryState) {
    SleepRecoveryState.low => 100,
    SleepRecoveryState.moderate => 50,
    SleepRecoveryState.ready || SleepRecoveryState.unknown => 0,
  };

  bool get hasData =>
      steps > 0 ||
      activeMinutes > 0 ||
      activeCalories > 0 ||
      latestHeartRateBpm != null ||
      sleepDurationMinutes > 0 ||
      sleepQualityIndex != null;
}

enum SleepRecoveryState { unknown, low, moderate, ready }

class HealthServiceException implements Exception {
  const HealthServiceException(this.code);
  final String code;
}

/// Foreground coordinator for consent-gated health sync. Updates are refreshed
/// every 15 minutes while the app is active and when the app resumes. The
/// service never requests permissions in the background.
class HealthService {
  HealthService({Health? health}) : _health = health ?? Health();

  static const Duration syncInterval = Duration(minutes: 15);
  static const List<HealthDataType> _types = [
    HealthDataType.STEPS,
    HealthDataType.ACTIVE_ENERGY_BURNED,
    HealthDataType.HEART_RATE,
    HealthDataType.WORKOUT,
    HealthDataType.SLEEP_ASLEEP,
    HealthDataType.SLEEP_DEEP,
    HealthDataType.SLEEP_LIGHT,
    HealthDataType.SLEEP_REM,
    HealthDataType.SLEEP_AWAKE,
    HealthDataType.SLEEP_IN_BED,
    HealthDataType.SLEEP_SESSION,
  ];
  static const List<HealthDataAccess> _readAccess = [
    HealthDataAccess.READ,
    HealthDataAccess.READ,
    HealthDataAccess.READ,
    HealthDataAccess.READ,
    HealthDataAccess.READ,
    HealthDataAccess.READ,
    HealthDataAccess.READ,
    HealthDataAccess.READ,
    HealthDataAccess.READ,
    HealthDataAccess.READ,
    HealthDataAccess.READ,
  ];

  final Health _health;
  Timer? _timer;
  bool _configured = false;
  bool _disposed = false;

  Future<void> _configure() async {
    if (_configured) return;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      throw const HealthServiceException('healthUnsupported');
    }
    try {
      await _health.configure();
      _configured = true;
    } catch (_) {
      throw const HealthServiceException('healthUnavailable');
    }
  }

  /// Shows the platform's permission sheet only after an explicit user action.
  Future<HealthSnapshot> connectAndSync() async {
    await _configure();
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final activityPermission = await Permission.activityRecognition
            .request();
        if (!activityPermission.isGranted) {
          throw const HealthServiceException('healthPermissionDenied');
        }
      }
      final alreadyGranted = await _health.hasPermissions(
        _types,
        permissions: _readAccess,
      );
      final granted =
          alreadyGranted == true ||
          await _health.requestAuthorization(_types, permissions: _readAccess);
      if (!granted) {
        throw const HealthServiceException('healthPermissionDenied');
      }
      return await _readToday();
    } on HealthServiceException {
      rethrow;
    } catch (_) {
      throw const HealthServiceException('healthUnavailable');
    }
  }

  /// Returns null if the user has not previously granted all requested data.
  /// This lets periodic refreshes remain silent and consent respecting.
  Future<HealthSnapshot?> syncIfAuthorized() async {
    if (kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android ||
        _disposed) {
      return null;
    }
    try {
      await _configure();
      final granted = await _health.hasPermissions(
        _types,
        permissions: _readAccess,
      );
      if (granted != true) return null;
      return await _readToday();
    } catch (_) {
      return null;
    }
  }

  void startPeriodicSync({required ValueChanged<HealthSnapshot> onSnapshot}) {
    _timer?.cancel();
    _timer = Timer.periodic(syncInterval, (_) async {
      final snapshot = await syncIfAuthorized();
      if (!_disposed && snapshot != null) onSnapshot(snapshot);
    });
  }

  void stopPeriodicSync() {
    _timer?.cancel();
    _timer = null;
  }

  Future<HealthSnapshot> _readToday() async {
    final now = DateTime.now();
    final midnight = DateTime(now.year, now.month, now.day);
    // Sleep commonly starts the previous evening, so include a full day when
    // reading records while still calculating today's activity separately.
    final sleepWindowStart = now.subtract(const Duration(hours: 24));
    final rawSteps = await _health.getTotalStepsInInterval(midnight, now);
    final records = _health.removeDuplicates(
      await _health.getHealthDataFromTypes(
        types: _types,
        startTime: sleepWindowStart,
        endTime: now,
      ),
    );

    var activeCalories = 0.0;
    var latestHeartRate = 0.0;
    DateTime? heartRateTime;
    final workoutIntervals = <({DateTime start, DateTime end})>[];
    final detailedSleepIntervals = <({DateTime start, DateTime end})>[];
    final asleepIntervals = <({DateTime start, DateTime end})>[];
    final sessionIntervals = <({DateTime start, DateTime end})>[];
    int? sleepQualityIndex;

    for (final point in records) {
      final quality = _readSleepQualityIndex(point.metadata);
      if (quality != null &&
          (sleepQualityIndex == null || quality > sleepQualityIndex)) {
        sleepQualityIndex = quality;
      }
      if (point.type == HealthDataType.ACTIVE_ENERGY_BURNED &&
          !point.dateTo.isBefore(midnight) &&
          point.value is NumericHealthValue) {
        final value = (point.value as NumericHealthValue).numericValue
            .toDouble();
        if (value.isFinite && value > 0 && value <= 10000) {
          activeCalories += value;
        }
      } else if (point.type == HealthDataType.HEART_RATE &&
          !point.dateTo.isBefore(midnight) &&
          point.value is NumericHealthValue) {
        final value = (point.value as NumericHealthValue).numericValue
            .toDouble();
        if (value.isFinite &&
            value >= 20 &&
            value <= 260 &&
            (heartRateTime == null || point.dateTo.isAfter(heartRateTime))) {
          latestHeartRate = value;
          heartRateTime = point.dateTo;
        }
      } else if (point.type == HealthDataType.WORKOUT) {
        final start = point.dateFrom.isBefore(midnight)
            ? midnight
            : point.dateFrom;
        final end = point.dateTo.isAfter(now) ? now : point.dateTo;
        if (end.isAfter(start)) workoutIntervals.add((start: start, end: end));
      } else if (point.type == HealthDataType.SLEEP_DEEP ||
          point.type == HealthDataType.SLEEP_LIGHT ||
          point.type == HealthDataType.SLEEP_REM) {
        if (point.dateTo.isAfter(point.dateFrom)) {
          detailedSleepIntervals.add((
            start: point.dateFrom,
            end: point.dateTo,
          ));
        }
      } else if (point.type == HealthDataType.SLEEP_ASLEEP) {
        if (point.dateTo.isAfter(point.dateFrom)) {
          asleepIntervals.add((start: point.dateFrom, end: point.dateTo));
        }
      } else if (point.type == HealthDataType.SLEEP_SESSION) {
        if (point.dateTo.isAfter(point.dateFrom)) {
          sessionIntervals.add((start: point.dateFrom, end: point.dateTo));
        }
      }
    }

    final sleepDurationMinutes = _uniqueMinutes(
      detailedSleepIntervals.isNotEmpty
          ? detailedSleepIntervals
          : asleepIntervals,
    );

    final steps = rawSteps == null || rawSteps < 0
        ? 0
        : rawSteps.clamp(0, 200000).toInt();
    return HealthSnapshot(
      steps: steps,
      activeMinutes: _uniqueMinutes(workoutIntervals),
      activeCalories: activeCalories.isFinite
          ? activeCalories.round().clamp(0, 10000).toInt()
          : 0,
      latestHeartRateBpm: latestHeartRate > 0 ? latestHeartRate.round() : null,
      sleepDurationMinutes: sleepDurationMinutes > 0
          ? sleepDurationMinutes
          : _uniqueMinutes(sessionIntervals),
      sleepQualityIndex: sleepQualityIndex,
      syncedAt: now,
    );
  }

  int? _readSleepQualityIndex(Map<String, dynamic>? metadata) {
    if (metadata == null) return null;
    for (final entry in metadata.entries) {
      final key = entry.key.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
      if (key != 'sleepqualityindex' &&
          key != 'sleepquality' &&
          key != 'sleepscore' &&
          key != 'sleepqualityscore') {
        continue;
      }
      final raw = entry.value;
      final value = raw is num ? raw.toDouble() : double.tryParse('$raw');
      if (value != null && value.isFinite && value >= 0 && value <= 100) {
        return value.round();
      }
    }
    return null;
  }

  int _uniqueMinutes(List<({DateTime start, DateTime end})> intervals) {
    if (intervals.isEmpty) return 0;
    intervals.sort((a, b) => a.start.compareTo(b.start));
    var start = intervals.first.start;
    var end = intervals.first.end;
    var seconds = 0;
    for (final interval in intervals.skip(1)) {
      if (!interval.start.isAfter(end)) {
        if (interval.end.isAfter(end)) end = interval.end;
      } else {
        seconds += end.difference(start).inSeconds;
        start = interval.start;
        end = interval.end;
      }
    }
    seconds += end.difference(start).inSeconds;
    return (seconds ~/ 60).clamp(0, 1440);
  }

  void dispose() {
    _disposed = true;
    stopPeriodicSync();
  }
}
