import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'app_localizations.dart';
import 'models/fitness_profile.dart';
import 'models/workout_context.dart';
import 'theme/app_theme.dart';

class WorkoutScreen extends StatefulWidget {
  const WorkoutScreen({
    required this.goal,
    required this.onActivityLogged,
    required this.onCoachContextChanged,
    super.key,
  });

  final FitnessGoal goal;
  final VoidCallback onActivityLogged;
  final ValueChanged<WorkoutCoachContext> onCoachContextChanged;

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  static const int _maxExercises = 30;
  static const int _maxSetsPerExercise = 20;
  static const Duration _defaultRest = Duration(seconds: 90);

  final List<_LoggedExercise> _exercises = [];
  final Stopwatch _stopwatch = Stopwatch();
  final SpeechToText _speech = SpeechToText();
  final TextEditingController _plateTargetController =
      TextEditingController(text: '60');
  int _nextId = 0;
  Timer? _stopwatchTicker;
  Timer? _restTicker;
  DateTime? _restEndsAt;
  int _restSeconds = 0;
  bool _voiceListening = false;
  String _voiceTranscript = '';

  @override
  void initState() {
    super.initState();
    _appendExercise('starterSquat', 3);
    _appendExercise('starterPress', 3);
    _appendExercise('starterPull', 3);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _publishCoachContext();
    });
  }

  @override
  void dispose() {
    _stopwatchTicker?.cancel();
    _restTicker?.cancel();
    _speech.stop();
    _plateTargetController.dispose();
    for (final exercise in _exercises) {
      exercise.dispose();
    }
    super.dispose();
  }

  void _appendExercise(String nameKey, int setCount) {
    if (_exercises.length >= _maxExercises || nameKey.isEmpty) return;
    _exercises.add(
      _LoggedExercise(
        id: _nextId++,
        nameKey: nameKey,
        name: '',
        setCount: setCount.clamp(1, _maxSetsPerExercise).toInt(),
      ),
    );
  }

  int get _completedSets => _exercises.fold<int>(
    0,
    (total, exercise) =>
        total + exercise.sets.where((set) => set.completed).length,
  );

  int get _totalSets => _exercises.fold<int>(
    0,
    (total, exercise) => total + exercise.sets.length,
  );

  void _publishCoachContext() {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    final completed = <WorkoutSetContext>[];
    for (final exercise in _exercises) {
      final exerciseName = exercise.nameKey == null
          ? exercise.name
          : l10n.text(exercise.nameKey!);
      for (final set in exercise.sets) {
        if (!set.completed) continue;
        final weight = double.tryParse(set.weight.text.replaceAll(',', '.'));
        final repetitions = int.tryParse(set.reps.text);
        if (weight == null ||
            !weight.isFinite ||
            weight < 0 ||
            weight > 1000 ||
            repetitions == null ||
            repetitions < 1 ||
            repetitions > 500) {
          continue;
        }
        completed.add(
          WorkoutSetContext(
            exercise: exerciseName,
            weightKg: weight,
            repetitions: repetitions,
            isWarmup: set.isWarmup,
          ),
        );
      }
    }
    widget.onCoachContextChanged(
      WorkoutCoachContext(completedSets: List.unmodifiable(completed)),
    );
  }

  void _onSetValuesChanged(_LoggedSet set) {
    if (!mounted || !set.completed) return;
    setState(() {});
    _publishCoachContext();
  }

  double get _loggedVolume {
    var volume = 0.0;
    for (final exercise in _exercises) {
      for (final set in exercise.sets) {
        if (!set.completed) continue;
        final weight = double.tryParse(set.weight.text.replaceAll(',', '.'));
        final reps = int.tryParse(set.reps.text);
        if (weight != null &&
            weight.isFinite &&
            weight >= 0 &&
            weight <= 1000 &&
            reps != null &&
            reps >= 0 &&
            reps <= 500) {
          volume += weight * reps;
        }
      }
    }
    return volume.isFinite ? volume : 0;
  }

  double get _estimatedOneRepMax {
    var best = 0.0;
    for (final exercise in _exercises) {
      for (final set in exercise.sets) {
        if (!set.completed || set.isWarmup) continue;
        final weight = double.tryParse(set.weight.text.replaceAll(',', '.'));
        final reps = int.tryParse(set.reps.text);
        if (weight == null ||
            !weight.isFinite ||
            weight <= 0 ||
            weight > 1000 ||
            reps == null ||
            reps < 1 ||
            reps > 12) {
          continue;
        }
        final estimate = weight * (1 + reps / 30);
        if (estimate.isFinite && estimate <= 1500 && estimate > best) {
          best = estimate;
        }
      }
    }
    return best;
  }

  void _toggleSet(_LoggedExercise exercise, _LoggedSet set, bool? value) {
    if (value == null || !_exercises.contains(exercise)) return;
    if (value) {
      final weight = double.tryParse(set.weight.text.replaceAll(',', '.'));
      final reps = int.tryParse(set.reps.text);
      if (weight == null ||
          !weight.isFinite ||
          weight < 0 ||
          weight > 1000 ||
          reps == null ||
          reps < 1 ||
          reps > 500) {
        _showMessage('setInputInvalid');
        return;
      }
    }
    try {
      setState(() => set.completed = value);
      _publishCoachContext();
      if (value) {
        widget.onActivityLogged();
        _showMessage('setComplete');
        _startRestTimer(showMessage: false);
      }
    } catch (_) {
      _showMessage('setComplete');
    }
  }

  Future<void> _toggleVoiceLogging() async {
    if (_voiceListening) {
      await _speech.stop();
      if (mounted) setState(() => _voiceListening = false);
      return;
    }
    try {
      final l10n = AppLocalizations.of(context);
      final available = await _speech.initialize(
        onStatus: (status) {
          if (mounted && status != 'listening') {
            setState(() => _voiceListening = false);
          }
        },
      );
      if (!available || !mounted) {
        _showMessage('voiceUnavailable');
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
        _voiceListening = true;
        _voiceTranscript = '';
      });
      await _speech.listen(
        listenOptions: SpeechListenOptions(
          localeId: localeId,
          listenMode: ListenMode.dictation,
          partialResults: true,
          cancelOnError: true,
          listenFor: const Duration(seconds: 20),
          pauseFor: const Duration(seconds: 4),
        ),
        onResult: (result) {
          if (!mounted) return;
          setState(() {
            _voiceTranscript = String.fromCharCodes(
              result.recognizedWords.runes
                  .where(
                    (rune) =>
                        rune == 9 || rune == 10 || rune == 13 || rune >= 32,
                  )
                  .take(1000),
            );
          });
          if (result.finalResult) {
            setState(() => _voiceListening = false);
            _applyVoiceSet(result.recognizedWords);
          }
        },
      );
    } catch (_) {
      if (mounted) {
        setState(() => _voiceListening = false);
        _showMessage('voiceUnavailable');
      }
    }
  }

  void _applyVoiceSet(String phrase) {
    final normalizedPhrase = phrase
        .replaceAllMapped(RegExp('[٠-٩۰-۹]'), (match) {
          final code = match.group(0)!.codeUnitAt(0);
          final base = code >= 0x06F0 ? 0x06F0 : 0x0660;
          return String.fromCharCode(0x30 + code - base);
        })
        .replaceAll('٫', '.')
        .replaceAll('٬', '');
    final setMatch = RegExp(
      r'(?:set|series|serie|série|satz|مجموعة)\s*(\d+)',
      caseSensitive: false,
    ).firstMatch(normalizedPhrase);
    final weightMatch = RegExp(
      r'(\d+(?:[.,]\d+)?)\s*(?:kilos?|kilograms?|kg|كيلو)',
      caseSensitive: false,
    ).firstMatch(normalizedPhrase);
    final repsMatch = RegExp(
      r'(\d+)\s*(?:reps?|repetitions?|herhalingen?|wiederholungen?|répétitions?|repeticiones?|تكرارات?)',
      caseSensitive: false,
    ).firstMatch(normalizedPhrase);
    final setNumber = int.tryParse(setMatch?.group(1) ?? '');
    final weight = double.tryParse(
      (weightMatch?.group(1) ?? '').replaceAll(',', '.'),
    );
    final reps = int.tryParse(repsMatch?.group(1) ?? '');
    if (weight == null ||
        !weight.isFinite ||
        weight < 0 ||
        weight > 1000 ||
        reps == null ||
        reps < 1 ||
        reps > 500) {
      _showMessage('voiceSetFormat');
      return;
    }

    _LoggedExercise? targetExercise;
    _LoggedSet? targetSet;
    if (setNumber != null &&
        setNumber > 0 &&
        setNumber <= _maxSetsPerExercise) {
      for (final exercise in _exercises) {
        if (exercise.sets.length >= setNumber &&
            !exercise.sets[setNumber - 1].completed) {
          targetExercise = exercise;
          targetSet = exercise.sets[setNumber - 1];
          break;
        }
      }
    }
    if (targetSet == null) {
      for (final exercise in _exercises) {
        final index = exercise.sets.indexWhere((set) => !set.completed);
        if (index >= 0) {
          targetExercise = exercise;
          targetSet = exercise.sets[index];
          break;
        }
      }
    }
    if (targetExercise == null || targetSet == null) {
      _showMessage('noExercises');
      return;
    }
    targetSet.weight.text = weight.toString();
    targetSet.reps.text = '$reps';
    _toggleSet(targetExercise, targetSet, true);
  }

  void _addSet(_LoggedExercise exercise) {
    if (!_exercises.contains(exercise) ||
        exercise.sets.length >= _maxSetsPerExercise) {
      _showMessage('setLimit');
      return;
    }
    try {
      setState(() => exercise.sets.add(_LoggedSet()));
    } catch (_) {
      _showMessage('setAddError');
    }
  }

  void _removeExercise(_LoggedExercise exercise) {
    if (!_exercises.contains(exercise)) return;
    try {
      setState(() => _exercises.remove(exercise));
      exercise.dispose();
      _publishCoachContext();
    } catch (_) {
      _showMessage('exerciseRemoveError');
    }
  }

  Future<void> _addExercise() async {
    if (_exercises.length >= _maxExercises) {
      _showMessage('exerciseLimit');
      return;
    }
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _AddExerciseDialog(),
    );
    if (!mounted || name == null) return;
    final safeName = name.trim();
    if (safeName.isEmpty ||
        safeName.length > 48 ||
        safeName.runes.any((rune) => rune < 32 || rune == 127)) {
      _showMessage('invalidExercise');
      return;
    }
    try {
      setState(() => _appendCustomExercise(safeName));
    } catch (_) {
      _showMessage('exerciseAddError');
    }
  }

  void _appendCustomExercise(String name) {
    if (_exercises.length >= _maxExercises) return;
    _exercises.add(
      _LoggedExercise(id: _nextId++, nameKey: null, name: name, setCount: 3),
    );
  }

  void _startStopwatch() {
    if (_stopwatch.isRunning) return;
    try {
      _stopwatch.start();
      _stopwatchTicker?.cancel();
      _stopwatchTicker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
      setState(() {});
    } catch (_) {
      _showMessage('timerError');
    }
  }

  void _pauseStopwatch() {
    _stopwatch.stop();
    _stopwatchTicker?.cancel();
    _stopwatchTicker = null;
    if (mounted) setState(() {});
  }

  void _resetStopwatch() {
    _pauseStopwatch();
    _stopwatch.reset();
    if (mounted) setState(() {});
  }

  void _startRestTimer({bool showMessage = true}) {
    _restTicker?.cancel();
    _restEndsAt = DateTime.now().add(_defaultRest);
    _restSeconds = _defaultRest.inSeconds;
    _restTicker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final remaining = _restEndsAt!.difference(DateTime.now()).inSeconds;
      if (remaining <= 0) {
        timer.cancel();
        _restTicker = null;
        _restEndsAt = null;
        setState(() => _restSeconds = 0);
        _showMessage('timerDone');
      } else {
        setState(() => _restSeconds = remaining);
      }
    });
    if (mounted) setState(() {});
    if (showMessage) _showMessage('restStarted');
  }

  void _showMessage(String key) {
    if (!mounted) return;
    final message = AppLocalizations.of(context).text(key);
    ScaffoldMessenger.maybeOf(
      context,
    )?.showSnackBar(SnackBar(content: Text(message)));
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);
    return hours > 0
        ? '${_twoDigits(hours)}:${_twoDigits(minutes)}:${_twoDigits(seconds)}'
        : '${_twoDigits(minutes)}:${_twoDigits(seconds)}';
  }

  String _twoDigits(int value) => value.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final accent = Theme.of(context).colorScheme.primary;
    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontalPadding = constraints.maxWidth >= 900 ? 38.0 : 20.0;
        return ListView(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            26,
            horizontalPadding,
            32,
          ),
          children: [
            Text(
              l10n.text('strengthSession'),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: accent,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.text('workoutTitle'),
              style: Theme.of(
                context,
              ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.text('workoutSubtitle'),
              style: const TextStyle(color: AppColors.muted, height: 1.45),
            ),
            const SizedBox(height: 16),
            const _BarPathViewport(),
            const SizedBox(height: 16),
            _VoiceLoggingCard(
              listening: _voiceListening,
              transcript: _voiceTranscript,
              onToggle: _toggleVoiceLogging,
            ),
            const SizedBox(height: 16),
            _WorkoutTimerPanel(
              stopwatch: _formatDuration(_stopwatch.elapsed),
              stopwatchRunning: _stopwatch.isRunning,
              restRemaining: _formatDuration(Duration(seconds: _restSeconds)),
              restRunning: _restEndsAt != null,
              onStart: _startStopwatch,
              onPause: _pauseStopwatch,
              onReset: _resetStopwatch,
              onRest: () => _startRestTimer(),
            ),
            const SizedBox(height: 14),
            _SessionSummary(
              complete: _completedSets,
              total: _totalSets,
              volume: _loggedVolume,
              oneRepMax: _estimatedOneRepMax,
            ),
            const SizedBox(height: 13),
            _PlateCalculator(
              controller: _plateTargetController,
              onChanged: () => setState(() {}),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.text('exercises'),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: _addExercise,
                  icon: const Icon(Icons.add_rounded, size: 19),
                  label: Text(l10n.text('addExercise')),
                ),
              ],
            ),
            const SizedBox(height: 9),
            ..._exercises.indexed.map((entry) {
              final (index, exercise) = entry;
              return Padding(
                key: ValueKey(exercise.id),
                padding: const EdgeInsets.only(bottom: 12),
                child: _ExerciseCard(
                  number: index + 1,
                  exercise: exercise,
                  onAddSet: () => _addSet(exercise),
                  onRemove: () => _removeExercise(exercise),
                  onToggle: (set, value) => _toggleSet(exercise, set, value),
                  onSetTypeChanged: (set, isWarmup) {
                    setState(() => set.isWarmup = isWarmup);
                    _publishCoachContext();
                  },
                  onSetValueChanged: _onSetValuesChanged,
                  l10n: l10n,
                ),
              );
            }),
            if (_exercises.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 36),
                child: Center(
                  child: Text(
                    l10n.text('noExercises'),
                    style: const TextStyle(color: AppColors.muted),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _BarPathViewport extends StatelessWidget {
  const _BarPathViewport();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final accent = Theme.of(context).colorScheme.primary;
    return Semantics(
      label: l10n.text('barPathTitle'),
      child: AspectRatio(
        aspectRatio: 16 / 8.5,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF181A1B), Color(0xFF242825)],
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                CustomPaint(painter: _BarPathGridPainter()),
                PositionedDirectional(
                  top: 12,
                  start: 12,
                  child: _ViewportPill(
                    icon: Icons.auto_awesome_rounded,
                    label: l10n.text('barPathAiReady'),
                    color: accent,
                  ),
                ),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.videocam_outlined,
                        size: 34,
                        color: Colors.white.withValues(alpha: 0.78),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        l10n.text('barPathPreview'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.text('barPathHint'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                PositionedDirectional(
                  bottom: 12,
                  end: 12,
                  child: _ViewportPill(
                    icon: Icons.show_chart_rounded,
                    label: l10n.text('barPathTracking'),
                    color: AppColors.gold,
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.08),
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ViewportPill extends StatelessWidget {
  const _ViewportPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: AppColors.background.withValues(alpha: 0.82),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: color.withValues(alpha: 0.28)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

class _BarPathGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.055)
      ..strokeWidth = 1;
    for (var index = 1; index < 8; index++) {
      final x = size.width * index / 8;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var index = 1; index < 4; index++) {
      final y = size.height * index / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _VoiceLoggingCard extends StatelessWidget {
  const _VoiceLoggingCard({
    required this.listening,
    required this.transcript,
    required this.onToggle,
  });
  final bool listening;
  final String transcript;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final accent = Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 12, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.surfaceRaised,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.graphic_eq_rounded, color: accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.text('voiceWorkoutTitle'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 3),
                Text(
                  transcript.isEmpty
                      ? l10n.text(
                          listening ? 'voiceListening' : 'voiceWorkoutHint',
                        )
                      : transcript,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.muted, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filledTonal(
            tooltip: l10n.text(listening ? 'stopVoice' : 'startVoice'),
            onPressed: onToggle,
            icon: Icon(listening ? Icons.stop_rounded : Icons.mic_none_rounded),
            style: IconButton.styleFrom(
              foregroundColor: listening ? Colors.white : accent,
              backgroundColor: listening
                  ? AppColors.coral
                  : AppColors.surfaceRaised,
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkoutTimerPanel extends StatelessWidget {
  const _WorkoutTimerPanel({
    required this.stopwatch,
    required this.stopwatchRunning,
    required this.restRemaining,
    required this.restRunning,
    required this.onStart,
    required this.onPause,
    required this.onReset,
    required this.onRest,
  });

  final String stopwatch;
  final bool stopwatchRunning;
  final String restRemaining;
  final bool restRunning;
  final VoidCallback onStart;
  final VoidCallback onPause;
  final VoidCallback onReset;
  final VoidCallback onRest;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final accent = Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(18),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 480;
          final timerItems = [
            Expanded(
              child: _TimerValue(
                title: l10n.text('stopwatch'),
                value: stopwatch,
                active: stopwatchRunning,
                accent: accent,
              ),
            ),
            Container(width: 1, height: 42, color: AppColors.line),
            Expanded(
              child: _TimerValue(
                title: l10n.text('restTimer'),
                value: restRunning ? restRemaining : '01:30',
                active: restRunning,
                accent: accent,
              ),
            ),
          ];
          return Column(
            children: [
              Row(children: timerItems),
              const SizedBox(height: 13),
              if (compact)
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: _controls(l10n),
                )
              else
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: _controls(l10n),
                ),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _controls(AppLocalizations l10n) => [
    FilledButton.tonalIcon(
      onPressed: stopwatchRunning ? onPause : onStart,
      icon: Icon(
        stopwatchRunning ? Icons.pause_rounded : Icons.play_arrow_rounded,
      ),
      label: Text(l10n.text(stopwatchRunning ? 'pause' : 'start')),
    ),
    OutlinedButton.icon(
      onPressed: onReset,
      icon: const Icon(Icons.restart_alt_rounded),
      label: Text(l10n.text('reset')),
    ),
    OutlinedButton.icon(
      onPressed: onRest,
      icon: const Icon(Icons.hourglass_bottom_rounded),
      label: Text(l10n.text('startRest')),
    ),
  ];
}

class _TimerValue extends StatelessWidget {
  const _TimerValue({
    required this.title,
    required this.value,
    required this.active,
    required this.accent,
  });

  final String title;
  final String value;
  final bool active;
  final Color accent;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        title,
        style: const TextStyle(
          color: AppColors.muted,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        value,
        style: TextStyle(
          color: active ? accent : Colors.white,
          fontFeatures: const [FontFeature.tabularFigures()],
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
      ),
    ],
  );
}

class _SessionSummary extends StatelessWidget {
  const _SessionSummary({
    required this.complete,
    required this.total,
    required this.volume,
    required this.oneRepMax,
  });

  final int complete;
  final int total;
  final double volume;
  final double oneRepMax;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final accent = Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _SummaryValue(
                  label: l10n.text('setsDone'),
                  value: '$complete / $total',
                  icon: Icons.check_circle_outline_rounded,
                  accent: accent,
                ),
              ),
              Container(width: 1, height: 40, color: AppColors.line),
              Expanded(
                child: _SummaryValue(
                  label: l10n.text('volume'),
                  value: '${volume.toStringAsFixed(volume % 1 == 0 ? 0 : 1)} kg',
                  icon: Icons.monitor_weight_outlined,
                  accent: accent,
                ),
              ),
            ],
          ),
          if (oneRepMax > 0) ...[
            const SizedBox(height: 13),
            const Divider(height: 1),
            const SizedBox(height: 12),
            _SummaryValue(
              label: _coachLabel(context, 'Estimated 1RM · Epley', 'Geschatte 1RM · Epley', 'أقصى تكرار تقديري · إيبيلي'),
              value: '${oneRepMax.toStringAsFixed(1)} kg',
              icon: Icons.trending_up_rounded,
              accent: accent,
            ),
          ],
        ],
      ),
    );
  }
}

String _coachLabel(BuildContext context, String en, String nl, String ar) {
  return switch (AppLocalizations.of(context).locale.languageCode) {
    'nl' => nl,
    'ar' => ar,
    _ => en,
  };
}

class _PlateCalculator extends StatelessWidget {
  const _PlateCalculator({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final target = double.tryParse(controller.text.replaceAll(',', '.'));
    final validTarget = target != null &&
        target.isFinite &&
        target >= 20 &&
        target <= 500;
    final platesPerSide = validTarget ? _platesFor(target) : const <double>[];
    final title = _coachLabel(
      context,
      'Barbell plate calculator',
      'Halterschijvencalculator',
      'حاسبة أوزان البار',
    );
    final targetLabel = _coachLabel(
      context,
      'Target weight (kg)',
      'Doelgewicht (kg)',
      'الوزن المستهدف (كغ)',
    );
    final perSide = _coachLabel(
      context,
      'Each side · 20 kg bar',
      'Per kant · stang 20 kg',
      'لكل جانب · بار ٢٠ كغ',
    );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.fitness_center_rounded,
                  size: 18, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 9),
              Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700))),
              SizedBox(
                width: 108,
                child: TextField(
                  controller: controller,
                  textAlign: TextAlign.end,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    LengthLimitingTextInputFormatter(5),
                    FilteringTextInputFormatter.allow(RegExp(r'^\d{0,3}[.,]?\d{0,1}$')),
                  ],
                  onChanged: (_) => onChanged(),
                  decoration: InputDecoration(
                    labelText: targetLabel,
                    suffixText: 'kg',
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(perSide,
              style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 9),
          if (validTarget)
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: platesPerSide.isEmpty
                  ? [
                      _PlateChip(
                        text: _coachLabel(context, 'No plates', 'Geen schijven', 'بدون أوزان'),
                        weight: 0,
                      ),
                    ]
                  : platesPerSide
                      .map((weight) => _PlateChip(
                            text: '${weight % 1 == 0 ? weight.toInt() : weight} kg',
                            weight: weight,
                          ))
                      .toList(growable: false),
            )
          else
            Text(
              _coachLabel(context, 'Enter a weight from 20 to 500 kg.', 'Vul een gewicht tussen 20 en 500 kg in.', 'أدخل وزنًا من ٢٠ إلى ٥٠٠ كغ.'),
              style: const TextStyle(color: AppColors.coral, fontSize: 12),
            ),
        ],
      ),
    );
  }

  static List<double> _platesFor(double totalWeight) {
    var remaining = ((totalWeight - 20) / 2).clamp(0, 240).toDouble();
    const sizes = [25.0, 20.0, 15.0, 10.0, 5.0, 2.5, 1.25, 0.5, 0.25];
    final plates = <double>[];
    for (final size in sizes) {
      while (remaining >= size - 0.001 && plates.length < 32) {
        plates.add(size);
        remaining -= size;
      }
    }
    return plates;
  }
}

class _PlateChip extends StatelessWidget {
  const _PlateChip({required this.text, required this.weight});

  final String text;
  final double weight;

  @override
  Widget build(BuildContext context) {
    final color = switch (weight) {
      >= 20 => const Color(0xFFB95048),
      >= 10 => const Color(0xFF3D7A64),
      >= 5 => const Color(0xFF476FA0),
      _ => const Color(0xFF777B7D),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.17),
        border: Border.all(color: color.withValues(alpha: 0.55)),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(text,
          style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700)),
    );
  }
}

class _SummaryValue extends StatelessWidget {
  const _SummaryValue({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Icon(icon, color: accent, size: 19),
      const SizedBox(width: 10),
      Flexible(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 9,
                letterSpacing: 0.7,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              value,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    ],
  );
}

class _ExerciseCard extends StatelessWidget {
  const _ExerciseCard({
    required this.number,
    required this.exercise,
    required this.onAddSet,
    required this.onRemove,
    required this.onToggle,
    required this.onSetTypeChanged,
    required this.onSetValueChanged,
    required this.l10n,
  });

  final int number;
  final _LoggedExercise exercise;
  final VoidCallback onAddSet;
  final VoidCallback onRemove;
  final void Function(_LoggedSet, bool?) onToggle;
  final void Function(_LoggedSet, bool) onSetTypeChanged;
  final ValueChanged<_LoggedSet> onSetValueChanged;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.fromLTRB(15, 14, 15, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.surfaceRaised,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Text(
                  number.toString().padLeft(2, '0'),
                  style: TextStyle(
                    color: accent,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  exercise.nameKey == null
                      ? exercise.name
                      : l10n.text(exercise.nameKey!),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
              IconButton(
                tooltip: l10n.text('removeExercise'),
                onPressed: onRemove,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.close_rounded, size: 19),
                color: AppColors.muted,
              ),
            ],
          ),
          const SizedBox(height: 9),
          ...exercise.sets.indexed.map((entry) {
            final (index, set) = entry;
            return Padding(
              padding: const EdgeInsets.only(top: 7),
              child: _SetRow(
                number: index + 1,
                set: set,
                onToggle: (value) => onToggle(set, value),
                onTypeChanged: (isWarmup) => onSetTypeChanged(set, isWarmup),
                onValueChanged: () => onSetValueChanged(set),
                l10n: l10n,
              ),
            );
          }),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: onAddSet,
              icon: const Icon(Icons.add_rounded, size: 17),
              label: Text(l10n.text('addSet')),
              style: TextButton.styleFrom(
                foregroundColor: accent,
                visualDensity: VisualDensity.compact,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SetRow extends StatelessWidget {
  const _SetRow({
    required this.number,
    required this.set,
    required this.onToggle,
    required this.onTypeChanged,
    required this.onValueChanged,
    required this.l10n,
  });

  final int number;
  final _LoggedSet set;
  final ValueChanged<bool?> onToggle;
  final ValueChanged<bool> onTypeChanged;
  final VoidCallback onValueChanged;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final completed = set.completed;
    final accent = Theme.of(context).colorScheme.primary;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsetsDirectional.fromSTEB(9, 8, 5, 8),
      decoration: BoxDecoration(
        color: completed ? const Color(0xFF1C2A21) : AppColors.surfaceRaised,
        border: Border.all(
          color: completed ? const Color(0xFF365742) : AppColors.line,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 25,
                child: Text(
                  number.toString().padLeft(2, '0'),
                  style: TextStyle(
                    color: completed
                        ? const Color(0xFFB4D0BA)
                        : AppColors.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                flex: 5,
                child: _numericField(
                  set.weight,
                  l10n.text('weightKg'),
                  onChanged: onValueChanged,
                  decimal: true,
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                flex: 3,
                child: _numericField(
                  set.reps,
                  l10n.text('reps'),
                  onChanged: onValueChanged,
                ),
              ),
              Checkbox.adaptive(
                value: completed,
                onChanged: onToggle,
                visualDensity: VisualDensity.compact,
                semanticLabel: '${l10n.text('setNumber')} $number',
              ),
            ],
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: 28, top: 3),
              child: FilterChip(
                selected: set.isWarmup,
                onSelected: (value) => onTypeChanged(value),
                avatar: Icon(
                  set.isWarmup
                      ? Icons.waves_rounded
                      : Icons.fitness_center_rounded,
                  size: 15,
                ),
                label: Text(l10n.text(set.isWarmup ? 'warmup' : 'working')),
                visualDensity: VisualDensity.compact,
                selectedColor: accent.withValues(alpha: 0.18),
                side: BorderSide(color: set.isWarmup ? accent : AppColors.line),
                labelStyle: TextStyle(
                  color: set.isWarmup ? accent : AppColors.muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _numericField(
    TextEditingController controller,
    String label, {
    required VoidCallback onChanged,
    bool decimal = false,
  }) => TextField(
    controller: controller,
    onChanged: (_) => onChanged(),
    keyboardType: TextInputType.numberWithOptions(decimal: decimal),
    inputFormatters: [
      TextInputFormatter.withFunction((oldValue, newValue) {
        final pattern = decimal
            ? RegExp(r'^\d{0,4}(?:[.,]\d{0,2})?$')
            : RegExp(r'^\d{0,3}$');
        if (!pattern.hasMatch(newValue.text)) return oldValue;
        if (newValue.text.isEmpty) return newValue;
        final parsed = decimal
            ? double.tryParse(newValue.text.replaceAll(',', '.'))
            : int.tryParse(newValue.text);
        final maximum = decimal ? 1000 : 500;
        if (parsed == null || !parsed.isFinite || parsed > maximum) {
          return oldValue;
        }
        return newValue;
      }),
    ],
    maxLength: decimal ? 7 : 3,
    decoration: InputDecoration(
      labelText: label,
      counterText: '',
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 9, vertical: 11),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(11)),
    ),
    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
  );
}

class _AddExerciseDialog extends StatefulWidget {
  const _AddExerciseDialog();

  @override
  State<_AddExerciseDialog> createState() => _AddExerciseDialogState();
}

class _AddExerciseDialogState extends State<_AddExerciseDialog> {
  final _controller = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final name = _controller.text.trim();
    if (name.runes.any((rune) => rune < 32 || rune == 127)) return;
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text(l10n.text('addExercise')),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          maxLength: 48,
          inputFormatters: [
            LengthLimitingTextInputFormatter(48),
            FilteringTextInputFormatter.deny(
              RegExp(r'[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F]'),
            ),
          ],
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: l10n.text('exerciseName'),
            hintText: l10n.text('exerciseNameHint'),
          ),
          validator: (value) {
            final name = (value ?? '').trim();
            if (name.isEmpty ||
                name.length > 48 ||
                name.runes.any((rune) => rune < 32 || rune == 127)) {
              return l10n.text('invalidExercise');
            }
            return null;
          },
          onFieldSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.text('cancel')),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.text('addExercise'))),
      ],
    );
  }
}

class _LoggedExercise {
  _LoggedExercise({
    required this.id,
    required this.nameKey,
    required this.name,
    required int setCount,
  }) : sets = List.generate(setCount, (_) => _LoggedSet());

  final int id;
  final String? nameKey;
  final String name;
  final List<_LoggedSet> sets;

  void dispose() {
    for (final set in sets) {
      set.dispose();
    }
  }
}

class _LoggedSet {
  _LoggedSet()
    : weight = TextEditingController(text: '0'),
      reps = TextEditingController(text: '8');

  final TextEditingController weight;
  final TextEditingController reps;
  bool completed = false;
  bool isWarmup = false;

  void dispose() {
    weight.dispose();
    reps.dispose();
  }
}
