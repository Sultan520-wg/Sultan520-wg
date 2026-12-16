import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_localizations.dart';
import 'models/fitness_profile.dart';
import 'models/weight_entry.dart';
import 'theme/app_theme.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    required this.profile,
    required this.waterIntakeMl,
    required this.weightHistory,
    required this.activeStreak,
    required this.onProfileSaved,
    required this.onWaterAdded,
    required this.onProfileDeleted,
    super.key,
  });

  final FitnessProfile? profile;
  final int waterIntakeMl;
  final List<WeightEntry> weightHistory;
  final int activeStreak;
  final ValueChanged<FitnessProfile> onProfileSaved;
  final VoidCallback onWaterAdded;
  final VoidCallback onProfileDeleted;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final currentProfile = profile;
    final horizontalPadding =
        MediaQuery.sizeOf(context).width >= 900 ? 38.0 : 20.0;

    if (currentProfile == null) {
      return SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              padding: EdgeInsets.all(horizontalPadding),
              children: [
                Text(
                  l10n.text('profileSetupEyebrow'),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 9),
                Text(
                  l10n.text('profileSetupTitle'),
                  style: Theme.of(context)
                      .textTheme
                      .headlineMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(l10n.text('profileSetupDescription'),
                    style:
                        const TextStyle(color: AppColors.muted, height: 1.5)),
                const SizedBox(height: 22),
                _ProfilePanel(
                  child: _ProfileForm(
                    initial: null,
                    submitLabel: l10n.text('saveProfile'),
                    onSave: onProfileSaved,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final bodyFat = _estimateBodyFat(currentProfile);
    final waterProgress = (waterIntakeMl / 2500).clamp(0.0, 1.0).toDouble();
    return LayoutBuilder(
      builder: (context, constraints) {
        return ListView(
          padding:
              EdgeInsets.fromLTRB(horizontalPadding, 26, horizontalPadding, 34),
          children: [
            Text(
              l10n.text('profileTitle'),
              style: Theme.of(context)
                  .textTheme
                  .headlineMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 7),
            Text(l10n.text('profileDescription'),
                style: const TextStyle(color: AppColors.muted, height: 1.5)),
            const SizedBox(height: 20),
            _ProfileSummary(profile: currentProfile),
            const SizedBox(height: 13),
            _WeightTrendCard(entries: weightHistory),
            const SizedBox(height: 23),
            Text(
              l10n.text('profileMetrics'),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.muted,
                    letterSpacing: 1,
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 11),
            if (constraints.maxWidth >= 760)
              Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _WaterMetric(
                      amount: waterIntakeMl,
                      progress: waterProgress,
                      onAdd: onWaterAdded,
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                      child: _MetricCard(
                    label: l10n.text('bodyFatEstimate'),
                    value: '${bodyFat.toStringAsFixed(1)}%',
                    detail: l10n.text('estimated'),
                    icon: Icons.donut_large_rounded,
                  )),
                  const SizedBox(width: 13),
                  Expanded(
                      child: _MetricCard(
                    label: l10n.text('activeStreak'),
                    value: '$activeStreak',
                    detail: l10n.text('trackingDays'),
                    icon: Icons.local_fire_department_outlined,
                  )),
                ],
              )
            else
              Column(
                children: [
                  _WaterMetric(
                      amount: waterIntakeMl,
                      progress: waterProgress,
                      onAdd: onWaterAdded),
                  const SizedBox(height: 12),
                  _MetricCard(
                    label: l10n.text('bodyFatEstimate'),
                    value: '${bodyFat.toStringAsFixed(1)}%',
                    detail: l10n.text('estimated'),
                    icon: Icons.donut_large_rounded,
                  ),
                  const SizedBox(height: 12),
                  _MetricCard(
                    label: l10n.text('activeStreak'),
                    value: '$activeStreak',
                    detail: l10n.text('trackingDays'),
                    icon: Icons.local_fire_department_outlined,
                  ),
                ],
              ),
            const SizedBox(height: 22),
            OutlinedButton.icon(
              onPressed: () => _editProfile(context, currentProfile),
              icon: const Icon(Icons.edit_outlined),
              label: Text(l10n.text('editProfile')),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: () => _confirmDelete(context),
              icon: const Icon(Icons.delete_outline_rounded),
              label: Text(l10n.text('deleteProfile')),
              style: TextButton.styleFrom(foregroundColor: AppColors.coral),
            ),
          ],
        );
      },
    );
  }

  Future<void> _editProfile(
      BuildContext context, FitnessProfile current) async {
    final updated = await showDialog<FitnessProfile>(
      context: context,
      builder: (_) => _ProfileEditorDialog(initial: current),
    );
    if (updated != null) onProfileSaved(updated);
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(l10n.text('deleteProfile')),
        content: Text(l10n.text('deleteProfileConfirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.text('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.coral),
            child: Text(l10n.text('deleteProfileAction')),
          ),
        ],
      ),
    );
    if (confirmed == true) onProfileDeleted();
  }
}

class _WeightTrendCard extends StatefulWidget {
  const _WeightTrendCard({required this.entries});

  final List<WeightEntry> entries;

  @override
  State<_WeightTrendCard> createState() => _WeightTrendCardState();
}

class _WeightTrendCardState extends State<_WeightTrendCard> {
  int _days = 30;

  String _rangeLabel(BuildContext context, int days) {
    final code = AppLocalizations.of(context).locale.languageCode;
    if (code == 'nl') return switch (days) { 7 => '7 dagen', 30 => 'Maand', _ => 'Jaar' };
    if (code == 'ar') return switch (days) { 7 => '٧ أيام', 30 => 'شهر', _ => 'سنة' };
    return switch (days) { 7 => '7 days', 30 => 'Month', _ => 'Year' };
  }

  @override
  Widget build(BuildContext context) {
    final code = AppLocalizations.of(context).locale.languageCode;
    final title = code == 'nl'
        ? 'Gewichtsverloop'
        : code == 'ar'
            ? 'تغيّر الوزن'
            : 'Weight trend';
    final now = DateUtils.dateOnly(DateTime.now());
    final cutoff = now.subtract(Duration(days: _days - 1));
    final visible = widget.entries
        .where((entry) => !DateUtils.dateOnly(entry.date).isBefore(cutoff))
        .toList(growable: false)
      ..sort((a, b) => a.date.compareTo(b.date));
    final value = visible.isEmpty
        ? null
        : '${visible.last.weightKg.toStringAsFixed(1)} kg';
    return Container(
      padding: const EdgeInsets.all(17),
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
              Expanded(
                child: Text(title,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
              if (value != null)
                Text(value,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w800,
                    )),
            ],
          ),
          const SizedBox(height: 13),
          SegmentedButton<int>(
            segments: [
              for (final days in const [7, 30, 365])
                ButtonSegment<int>(
                  value: days,
                  label: Text(_rangeLabel(context, days)),
                ),
            ],
            selected: {_days},
            showSelectedIcon: false,
            onSelectionChanged: (selected) {
              if (selected.isNotEmpty) setState(() => _days = selected.first);
            },
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 154,
            width: double.infinity,
            child: visible.isEmpty
                ? Center(
                    child: Text(
                      code == 'nl'
                          ? 'Je gewicht wordt hier bijgehouden.'
                          : code == 'ar'
                              ? 'سيظهر سجل وزنك هنا.'
                              : 'Your weight history will appear here.',
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  )
                : CustomPaint(
                    painter: _WeightChartPainter(
                      entries: visible,
                      accent: Theme.of(context).colorScheme.primary,
                      gridColor: AppColors.line,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _WeightChartPainter extends CustomPainter {
  const _WeightChartPainter({
    required this.entries,
    required this.accent,
    required this.gridColor,
  });

  final List<WeightEntry> entries;
  final Color accent;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (entries.isEmpty || size.isEmpty) return;
    const inset = 12.0;
    final plot = Rect.fromLTRB(
      inset,
      inset,
      size.width - inset,
      size.height - inset,
    );
    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.75)
      ..strokeWidth = 1;
    for (var row = 0; row <= 3; row++) {
      final y = plot.top + plot.height * row / 3;
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), gridPaint);
    }
    final weights = entries.map((entry) => entry.weightKg).toList();
    var minimum = weights.reduce((a, b) => a < b ? a : b);
    var maximum = weights.reduce((a, b) => a > b ? a : b);
    if ((maximum - minimum).abs() < 0.2) {
      minimum -= 0.5;
      maximum += 0.5;
    } else {
      final padding = (maximum - minimum) * 0.15;
      minimum -= padding;
      maximum += padding;
    }
    final firstDate = entries.first.date;
    final span = entries.last.date.difference(firstDate).inMilliseconds;
    final points = <Offset>[];
    for (var index = 0; index < entries.length; index++) {
      final entry = entries[index];
      final elapsed = entry.date.difference(firstDate).inMilliseconds;
      final x = span <= 0
          ? plot.center.dx
          : plot.left + plot.width * elapsed / span;
      final y = plot.bottom -
          plot.height * (entry.weightKg - minimum) / (maximum - minimum);
      points.add(Offset(x, y));
    }
    final linePaint = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    if (points.length == 1) {
      canvas.drawCircle(points.single, 4.5, Paint()..color = accent);
    } else {
      canvas.drawPath(path, linePaint);
      for (final point in points) {
        canvas.drawCircle(point, 3.4, Paint()..color = accent);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WeightChartPainter oldDelegate) =>
      oldDelegate.entries != entries ||
      oldDelegate.accent != accent ||
      oldDelegate.gridColor != gridColor;
}

class _ProfileEditorDialog extends StatelessWidget {
  const _ProfileEditorDialog({required this.initial});

  final FitnessProfile initial;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text(l10n.text('editProfile')),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: _ProfileForm(
            initial: initial,
            submitLabel: l10n.text('saveChanges'),
            onSave: (profile) => Navigator.of(context).pop(profile),
            onCancel: () => Navigator.of(context).pop(),
          ),
        ),
      ),
    );
  }
}

class _ProfileForm extends StatefulWidget {
  const _ProfileForm({
    required this.initial,
    required this.submitLabel,
    required this.onSave,
    this.onCancel,
  });

  final FitnessProfile? initial;
  final String submitLabel;
  final ValueChanged<FitnessProfile> onSave;
  final VoidCallback? onCancel;

  @override
  State<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<_ProfileForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _weight;
  late final TextEditingController _height;
  late final TextEditingController _age;
  late FitnessGoal _goal;
  late BiologicalSex _sex;
  late ActivityLevel _activity;

  @override
  void initState() {
    super.initState();
    final profile = widget.initial;
    _weight = TextEditingController(text: profile?.weightKg.toString() ?? '72');
    _height =
        TextEditingController(text: profile?.heightCm.toString() ?? '175');
    _age = TextEditingController(text: profile?.age.toString() ?? '30');
    _goal = profile?.goal ?? FitnessGoal.maintain;
    _sex = profile?.sex ?? BiologicalSex.male;
    _activity = profile?.activityLevel ?? ActivityLevel.moderate;
  }

  @override
  void dispose() {
    _weight.dispose();
    _height.dispose();
    _age.dispose();
    super.dispose();
  }

  String? _validateNumber(String? value, double minimum, double maximum) {
    final parsed = double.tryParse((value ?? '').replaceAll(',', '.').trim());
    if (parsed == null ||
        !parsed.isFinite ||
        parsed < minimum ||
        parsed > maximum) {
      return AppLocalizations.of(context).text('invalidProfile');
    }
    return null;
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    try {
      final weight = double.parse(_weight.text.replaceAll(',', '.').trim());
      final height = double.parse(_height.text.replaceAll(',', '.').trim());
      final age = int.parse(_age.text.trim());
      if (!weight.isFinite ||
          !height.isFinite ||
          weight < 20 ||
          weight > 400 ||
          height < 100 ||
          height > 250 ||
          age < 13 ||
          age > 120) {
        return;
      }
      widget.onSave(FitnessProfile(
        goal: _goal,
        sex: _sex,
        weightKg: weight,
        heightCm: height,
        age: age,
        activityLevel: _activity,
      ));
    } on FormatException {
      // Validators prevent malformed values from reaching this conversion.
    } catch (_) {
      // Keep the form open if a local update fails.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<FitnessGoal>(
            initialValue: _goal,
            decoration: InputDecoration(labelText: l10n.text('goal')),
            items: [
              DropdownMenuItem(
                  value: FitnessGoal.loseWeight,
                  child: Text(l10n.text('goalLose'))),
              DropdownMenuItem(
                  value: FitnessGoal.gainWeight,
                  child: Text(l10n.text('goalGain'))),
              DropdownMenuItem(
                  value: FitnessGoal.maintain,
                  child: Text(l10n.text('goalMaintain'))),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _goal = value);
            },
          ),
          const SizedBox(height: 14),
          Text(l10n.text('sex'),
              style: const TextStyle(color: AppColors.muted)),
          const SizedBox(height: 8),
          SegmentedButton<BiologicalSex>(
            segments: [
              ButtonSegment(
                  value: BiologicalSex.male, label: Text(l10n.text('male'))),
              ButtonSegment(
                  value: BiologicalSex.female,
                  label: Text(l10n.text('female'))),
            ],
            selected: {_sex},
            onSelectionChanged: (values) {
              if (values.length == 1) setState(() => _sex = values.first);
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                  child: _decimalField(_weight, l10n.text('weight'), 20, 400)),
              const SizedBox(width: 9),
              Expanded(
                  child: _decimalField(_height, l10n.text('height'), 100, 250)),
              const SizedBox(width: 9),
              Expanded(child: _integerField(_age, l10n.text('age'), 13, 120)),
            ],
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<ActivityLevel>(
            initialValue: _activity,
            decoration: InputDecoration(labelText: l10n.text('activity')),
            items: [
              DropdownMenuItem(
                  value: ActivityLevel.low,
                  child: Text(l10n.text('activityLow'))),
              DropdownMenuItem(
                  value: ActivityLevel.moderate,
                  child: Text(l10n.text('activityModerate'))),
              DropdownMenuItem(
                  value: ActivityLevel.high,
                  child: Text(l10n.text('activityHigh'))),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _activity = value);
            },
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              if (widget.onCancel != null) ...[
                Expanded(
                  child: OutlinedButton(
                    onPressed: widget.onCancel,
                    child: Text(l10n.text('cancel')),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: FilledButton(
                  onPressed: _submit,
                  child: Text(widget.submitLabel),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _decimalField(TextEditingController controller, String label,
          double min, double max) =>
      TextFormField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9,.]'))
        ],
        decoration: InputDecoration(labelText: label),
        validator: (value) => _validateNumber(value, min, max),
      );

  Widget _integerField(
          TextEditingController controller, String label, int min, int max) =>
      TextFormField(
        controller: controller,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(labelText: label),
        validator: (value) {
          final parsed = int.tryParse((value ?? '').trim());
          if (parsed == null || parsed < min || parsed > max) {
            return AppLocalizations.of(context).text('invalidProfile');
          }
          return null;
        },
      );
}

class _ProfileSummary extends StatelessWidget {
  const _ProfileSummary({required this.profile});

  final FitnessProfile profile;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _ProfilePanel(
      child: Wrap(
        spacing: 28,
        runSpacing: 16,
        children: [
          _SummaryValue(
              label: l10n.text('goal'), value: _goalLabel(l10n, profile.goal)),
          _SummaryValue(
              label: l10n.text('weight'),
              value: '${profile.weightKg.toStringAsFixed(1)} kg'),
          _SummaryValue(
              label: l10n.text('height'),
              value: '${profile.heightCm.toStringAsFixed(0)} cm'),
          _SummaryValue(label: l10n.text('age'), value: '${profile.age}'),
        ],
      ),
    );
  }
}

class _SummaryValue extends StatelessWidget {
  const _SummaryValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label,
              style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      );
}

class _WaterMetric extends StatelessWidget {
  const _WaterMetric(
      {required this.amount, required this.progress, required this.onAdd});

  final int amount;
  final double progress;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _MetricCard(
      label: l10n.text('waterIntake'),
      value: '$amount / 2500 ${l10n.text('milliliterUnit')}',
      detail: l10n.text('waterTarget'),
      icon: Icons.water_drop_outlined,
      bottom: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: AppColors.surfaceRaised,
              valueColor:
                  AlwaysStoppedAnimation(Theme.of(context).colorScheme.primary),
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              onPressed: amount >= 5000 ? null : onAdd,
              icon: const Icon(Icons.add_rounded, size: 17),
              label: Text(l10n.text('addWater')),
              style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.detail,
    required this.icon,
    this.bottom,
  });

  final String label;
  final String value;
  final String detail;
  final IconData icon;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) => _ProfilePanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 19, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 14),
            Text(label,
                style: const TextStyle(color: AppColors.muted, fontSize: 12)),
            const SizedBox(height: 5),
            Text(value,
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 3),
            Text(detail,
                style: const TextStyle(
                    color: AppColors.muted, fontSize: 11, letterSpacing: 0.4)),
            if (bottom != null) bottom!,
          ],
        ),
      );
}

class _ProfilePanel extends StatelessWidget {
  const _ProfilePanel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(18),
        ),
        child: child,
      );
}

double _estimateBodyFat(FitnessProfile profile) {
  final heightMeters = profile.heightCm / 100;
  if (!heightMeters.isFinite || heightMeters <= 0) return 0;
  final bmi = profile.weightKg / (heightMeters * heightMeters);
  final sexFactor = profile.sex == BiologicalSex.male ? 1 : 0;
  final estimate = 1.2 * bmi + 0.23 * profile.age - 10.8 * sexFactor - 5.4;
  if (!estimate.isFinite) return 0;
  return estimate.clamp(0.0, 70.0).toDouble();
}

String _goalLabel(AppLocalizations l10n, FitnessGoal goal) => switch (goal) {
      FitnessGoal.loseWeight => l10n.text('goalLose'),
      FitnessGoal.gainWeight => l10n.text('goalGain'),
      FitnessGoal.maintain => l10n.text('goalMaintain'),
    };
