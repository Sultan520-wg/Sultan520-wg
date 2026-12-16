import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/fitness_profile.dart';
import '../theme/app_theme.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({required this.onComplete, super.key});

  final ValueChanged<FitnessProfile> onComplete;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _weightController = TextEditingController();
  final _heightController = TextEditingController();
  final _ageController = TextEditingController();
  FitnessGoal _goal = FitnessGoal.maintain;
  BiologicalSex _sex = BiologicalSex.male;
  ActivityLevel _activity = ActivityLevel.moderate;

  @override
  void dispose() {
    _weightController.dispose();
    _heightController.dispose();
    _ageController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    widget.onComplete(
      FitnessProfile(
        goal: _goal,
        sex: _sex,
        weightKg: double.parse(_weightController.text.replaceAll(',', '.')),
        heightCm: double.parse(_heightController.text.replaceAll(',', '.')),
        age: int.parse(_ageController.text),
        activityLevel: _activity,
      ),
    );
  }

  String? _rangeValidator(String? value, double minimum, double maximum) {
    final parsed = double.tryParse((value ?? '').replaceAll(',', '.'));
    if (parsed == null || parsed < minimum || parsed > maximum) {
      return 'Vul een waarde in van ${minimum.toInt()} tot ${maximum.toInt()}';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
                sliver: SliverList.list(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: AppColors.lime,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.bolt,
                              color: AppColors.background),
                        ),
                        const SizedBox(width: 11),
                        Text(
                          'CALIBRE',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    letterSpacing: 1.2,
                                    fontWeight: FontWeight.w800,
                                  ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 42),
                    Text(
                      'Jouw ritme.\nJouw resultaat.',
                      style:
                          Theme.of(context).textTheme.headlineLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                                height: 1.08,
                              ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Stel je profiel in voor een persoonlijk voedings- en trainingsplan.',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: AppColors.muted,
                            height: 1.5,
                          ),
                    ),
                    const SizedBox(height: 30),
                    _sectionLabel(context, 'MIJN DOEL'),
                    const SizedBox(height: 11),
                    ...FitnessGoal.values.map(_goalOption),
                    const SizedBox(height: 24),
                    _sectionLabel(context, 'BIOLOGISCH GESLACHT'),
                    const SizedBox(height: 11),
                    SegmentedButton<BiologicalSex>(
                      segments: BiologicalSex.values
                          .map((sex) => ButtonSegment(
                                value: sex,
                                label: Text(sex.label),
                              ))
                          .toList(),
                      selected: {_sex},
                      onSelectionChanged: (selection) =>
                          setState(() => _sex = selection.first),
                      style: ButtonStyle(
                        foregroundColor: WidgetStateProperty.resolveWith(
                          (states) => states.contains(WidgetState.selected)
                              ? AppColors.background
                              : AppColors.muted,
                        ),
                        backgroundColor: WidgetStateProperty.resolveWith(
                          (states) => states.contains(WidgetState.selected)
                              ? AppColors.lime
                              : AppColors.surface,
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    _sectionLabel(context, 'LICHAAMSGEGEVENS'),
                    const SizedBox(height: 11),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _numberField(
                            controller: _weightController,
                            label: 'Gewicht',
                            suffix: 'kg',
                            validator: (value) =>
                                _rangeValidator(value, 30, 300),
                            decimal: true,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _numberField(
                            controller: _heightController,
                            label: 'Lengte',
                            suffix: 'cm',
                            validator: (value) =>
                                _rangeValidator(value, 100, 250),
                            decimal: true,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _numberField(
                            controller: _ageController,
                            label: 'Leeftijd',
                            suffix: 'jr',
                            validator: (value) =>
                                _rangeValidator(value, 13, 100),
                            decimal: false,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    _sectionLabel(context, 'ACTIVITEITSNIVEAU'),
                    const SizedBox(height: 11),
                    DropdownButtonFormField<ActivityLevel>(
                      initialValue: _activity,
                      decoration: const InputDecoration(
                        labelText: 'Kies je gemiddelde activiteit',
                      ),
                      items: ActivityLevel.values
                          .map((level) => DropdownMenuItem(
                                value: level,
                                child: Text(level.label),
                              ))
                          .toList(),
                      onChanged: (value) {
                        if (value != null) setState(() => _activity = value);
                      },
                    ),
                    const SizedBox(height: 26),
                    SizedBox(
                      height: 54,
                      child: FilledButton.icon(
                        onPressed: _submit,
                        icon: const Icon(Icons.arrow_forward_rounded),
                        label: const Text('Bereken mijn plan'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.lime,
                          foregroundColor: AppColors.background,
                          textStyle:
                              const TextStyle(fontWeight: FontWeight.w800),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Je caloriebehoefte is een schatting op basis van de Mifflin-St Jeor-formule.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.muted,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _goalOption(FitnessGoal goal) {
    final selected = _goal == goal;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () => setState(() => _goal = goal),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: selected ? AppColors.surfaceRaised : AppColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected ? AppColors.lime : AppColors.line,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? AppColors.lime : AppColors.muted,
                size: 21,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(goal.label,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(
                      goal.description,
                      style:
                          const TextStyle(color: AppColors.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(BuildContext context, String text) => Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.muted,
              letterSpacing: 0.8,
              fontWeight: FontWeight.w800,
            ),
      );

  Widget _numberField({
    required TextEditingController controller,
    required String label,
    required String suffix,
    required String? Function(String?) validator,
    required bool decimal,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(
          decimal ? RegExp(r'[0-9,.]') : RegExp(r'[0-9]'),
        ),
      ],
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        suffixText: suffix,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
      ),
    );
  }
}
