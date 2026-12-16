import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/nutrition_targets.dart';
import '../services/meal_analyzer.dart';
import '../theme/app_theme.dart';

class MealScannerScreen extends StatefulWidget {
  const MealScannerScreen({super.key});

  @override
  State<MealScannerScreen> createState() => _MealScannerScreenState();
}

class _MealScannerScreenState extends State<MealScannerScreen> {
  final _picker = ImagePicker();
  final _analyzer = const MealAnalyzer();
  XFile? _image;
  MealNutrition? _result;
  bool _loading = false;
  String? _error;

  Future<void> _captureMeal() async {
    setState(() {
      _error = null;
      _result = null;
    });
    try {
      final image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (image == null || !mounted) return;
      setState(() {
        _image = image;
        _loading = true;
      });
      final result = await _analyzer.analyzeMeal(image);
      if (!mounted) return;
      setState(() {
        _result = result;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'De camera kon niet worden geopend. Controleer de cameratoegang en probeer opnieuw.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Maaltijd scannen'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
          children: [
            Text(
              'MAALTIJDANALYSE',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.lime,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
            ),
            const SizedBox(height: 7),
            Text(
              'Wat ligt er op je bord?',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 7),
            Text(
              'Maak een foto voor een voedingsinschatting.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.muted,
                  ),
            ),
            const SizedBox(height: 20),
            AspectRatio(
              aspectRatio: 4 / 3,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: _image == null
                    ? Container(
                        color: AppColors.surface,
                        child: const Center(
                          child: Icon(
                            Icons.center_focus_strong_rounded,
                            color: AppColors.muted,
                            size: 54,
                          ),
                        ),
                      )
                    : Image.file(File(_image!.path), fit: BoxFit.cover),
              ),
            ),
            const SizedBox(height: 15),
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: _loading ? null : _captureMeal,
                icon: Icon(_image == null ? Icons.photo_camera_outlined : Icons.refresh_rounded),
                label: Text(_image == null ? 'Maak een foto' : 'Maak een nieuwe foto'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.lime,
                  foregroundColor: AppColors.background,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  textStyle: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
            if (_loading) ...[
              const SizedBox(height: 24),
              const Center(
                child: Column(
                  children: [
                    CircularProgressIndicator(strokeWidth: 3),
                    SizedBox(height: 12),
                    Text('Voedingswaarden analyseren…'),
                  ],
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 15),
              Text(_error!, style: const TextStyle(color: AppColors.coral)),
            ],
            if (result != null) ...[
              const SizedBox(height: 22),
              Text(
                result.name,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  border: Border.all(color: AppColors.line),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    _nutritionRow(context, 'Calorieën', '${result.calories} kcal', AppColors.lime),
                    const Divider(height: 20, color: AppColors.line),
                    _nutritionRow(context, 'Eiwit', '${result.proteinGrams} g', AppColors.lime),
                    const SizedBox(height: 12),
                    _nutritionRow(context, 'Koolhydraten', '${result.carbohydrateGrams} g', AppColors.teal),
                    const SizedBox(height: 12),
                    _nutritionRow(context, 'Vet', '${result.fatGrams} g', AppColors.coral),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 52,
                child: FilledButton.icon(
                  onPressed: () => Navigator.of(context).pop(result),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Toevoegen aan dagoverzicht'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.surfaceRaised,
                    foregroundColor: AppColors.lime,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _nutritionRow(BuildContext context, String label, String value, Color color) => Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(label)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      );
}