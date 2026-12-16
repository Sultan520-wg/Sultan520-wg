import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'app_localizations.dart';
import 'models/nutrition_targets.dart';
import 'services/coach_connection_storage.dart';
import 'services/food_product_service.dart';
import 'theme/app_theme.dart';

const String _aiProxyUrl = String.fromEnvironment('AI_PROXY_URL');
const int _maxImageBytes = 12 * 1024 * 1024;
const int _maxResponseBytes = 32 * 1024;

enum _CameraMode { aiMeal, barcode }

class CameraScreen extends StatefulWidget {
  const CameraScreen({
    required this.onMealAnalyzed,
    this.onConnectAiCoach,
    super.key,
  });

  final ValueChanged<MealNutrition> onMealAnalyzed;
  final VoidCallback? onConnectAiCoach;

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  final ImagePicker _picker = ImagePicker();
  final MobileScannerController _barcodeController = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: const [
      BarcodeFormat.ean8,
      BarcodeFormat.ean13,
      BarcodeFormat.upcA,
      BarcodeFormat.upcE,
    ],
  );
  final _analysisClient = const _MealAnalysisClient();
  final FoodProductService _foodProductService = const FoodProductService();

  Uint8List? _imageBytes;
  MealNutrition? _analysis;
  bool _loading = false;
  bool _addedToDiary = false;
  String? _message;
  String? _error;
  _CameraMode _mode = _CameraMode.aiMeal;
  bool _barcodeLoading = false;
  bool _barcodeResolved = false;
  bool _barcodeLocked = false;

  @override
  void dispose() {
    _barcodeController.dispose();
    super.dispose();
  }

  Future<void> _captureImage() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _imageBytes = null;
      _analysis = null;
      _addedToDiary = false;
      _message = null;
      _error = null;
    });

    try {
      final image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 82,
        maxWidth: 1920,
        maxHeight: 1920,
      );
      if (!mounted) return;
      if (image == null) {
        setState(() => _loading = false);
        return;
      }

      final mimeType = image.mimeType?.toLowerCase();
      if (mimeType != null && !mimeType.startsWith('image/')) {
        throw const _RejectedImageException();
      }
      final fileLength = await image.length();
      if (fileLength <= 0 || fileLength > _maxImageBytes) {
        throw const _RejectedImageException();
      }

      final bytes = await image.readAsBytes();
      if (bytes.isEmpty || bytes.lengthInBytes > _maxImageBytes) {
        throw const _RejectedImageException();
      }
      if (!mounted) return;
      setState(() => _imageBytes = bytes);

      final connection = await CoachConnectionStorage.read();
      final configuredEndpoint = _aiProxyUrl.trim().isEmpty
          ? null
          : Uri.tryParse(_aiProxyUrl.trim());
      final endpoint =
          configuredEndpoint ??
          (connection == null
              ? null
              : CoachConnectionStorage.mealAnalysisEndpoint(
                  connection.endpoint,
                ));
      final result = await _analysisClient.analyze(
        bytes,
        endpoint: endpoint,
        accessToken: connection?.accessToken,
      );
      if (!mounted) return;
      setState(() {
        _analysis = result;
        _loading = false;
        _message = AppLocalizations.of(
          context,
        ).text(result == null ? 'imagePrepared' : 'analysisReady');
      });
    } on _RejectedImageException {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = AppLocalizations.of(context).text('imageSizeError');
      });
    } on _InvalidProxyException {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = AppLocalizations.of(context).text('proxyError');
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = AppLocalizations.of(context).text('analysisError');
      });
    }
  }

  void _addToDiary() {
    final result = _analysis;
    if (result == null || _addedToDiary) return;
    try {
      widget.onMealAnalyzed(result);
      if (!mounted) return;
      setState(() => _addedToDiary = true);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _error = AppLocalizations.of(context).text('diaryAddError'),
      );
    }
  }

  Future<void> _lookupBarcode(String rawBarcode) async {
    if (_barcodeLoading || _barcodeLocked || !mounted) return;
    setState(() {
      _barcodeLoading = true;
      _barcodeLocked = true;
      _error = null;
      _message = null;
    });
    try {
      final meal = await _foodProductService.lookupBarcode(
        rawBarcode,
        unnamedProductLabel: AppLocalizations.of(
          context,
        ).text('unknownProduct'),
      );
      if (!mounted) return;
      setState(() {
        _analysis = meal;
        _addedToDiary = false;
        _barcodeResolved = true;
        _message = AppLocalizations.of(context).text('barcodeFound');
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = AppLocalizations.of(context).text('barcodeLookupError');
      });
    } finally {
      if (mounted) setState(() => _barcodeLoading = false);
    }
  }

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
            34,
          ),
          children: [
            Text(
              l10n.text('cameraLabel'),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: accent,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.text('cameraTitle'),
              style: Theme.of(
                context,
              ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 7),
            Text(
              l10n.text('cameraSubtitle'),
              style: const TextStyle(color: AppColors.muted, height: 1.5),
            ),
            const SizedBox(height: 22),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: SegmentedButton<_CameraMode>(
                  segments: [
                    ButtonSegment(
                      value: _CameraMode.aiMeal,
                      icon: const Icon(Icons.auto_awesome_rounded),
                      label: Text(l10n.text('aiMealMode')),
                    ),
                    ButtonSegment(
                      value: _CameraMode.barcode,
                      icon: const Icon(Icons.qr_code_scanner_rounded),
                      label: Text(l10n.text('barcodeMode')),
                    ),
                  ],
                  selected: {_mode},
                  onSelectionChanged: (selection) {
                    if (selection.isEmpty) return;
                    setState(() {
                      _mode = selection.first;
                      _analysis = null;
                      _addedToDiary = false;
                      _barcodeResolved = false;
                      _barcodeLocked = false;
                      _barcodeLoading = false;
                      _message = null;
                      _error = null;
                    });
                  },
                ),
              ),
            ),
            const SizedBox(height: 14),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: AspectRatio(
                        aspectRatio: constraints.maxWidth < 520
                            ? 4 / 3
                            : 16 / 10,
                        child: _mode == _CameraMode.aiMeal
                            ? _imageView(l10n, accent)
                            : _barcodeView(l10n, accent),
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (_mode == _CameraMode.aiMeal)
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: FilledButton.icon(
                          onPressed: _loading ? null : _captureImage,
                          icon: Icon(
                            _imageBytes == null
                                ? Icons.photo_camera_outlined
                                : Icons.refresh_rounded,
                          ),
                          label: Text(
                            l10n.text(
                              _imageBytes == null
                                  ? 'openCamera'
                                  : 'retakePhoto',
                            ),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: accent,
                            foregroundColor: AppColors.background,
                            disabledBackgroundColor: AppColors.surfaceRaised,
                            disabledForegroundColor: AppColors.muted,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                            textStyle: const TextStyle(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      )
                    else if (_barcodeLocked)
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: OutlinedButton.icon(
                          onPressed: () => setState(() {
                            _barcodeResolved = false;
                            _barcodeLocked = false;
                            _analysis = null;
                            _addedToDiary = false;
                            _message = null;
                            _error = null;
                          }),
                          icon: const Icon(Icons.qr_code_scanner_rounded),
                          label: Text(
                            l10n.text(
                              _barcodeResolved
                                  ? 'scanAnotherProduct'
                                  : 'tryBarcodeAgain',
                            ),
                          ),
                        ),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Column(
                          children: [
                            Text(
                              l10n.text('barcodeHint'),
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              l10n.text('barcodeAttribution'),
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (_message != null) ...[
                      const SizedBox(height: 14),
                      _Notice(message: _message!, isError: false),
                      if (_analysis == null &&
                          _imageBytes != null &&
                          !_loading &&
                          widget.onConnectAiCoach != null)
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: TextButton.icon(
                            onPressed: widget.onConnectAiCoach,
                            icon: const Icon(Icons.link_rounded, size: 17),
                            label: Text(l10n.text('coachConnectAction')),
                          ),
                        ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 14),
                      _Notice(message: _error!, isError: true),
                    ],
                    if (_analysis != null) ...[
                      const SizedBox(height: 18),
                      _AnalysisCard(
                        meal: _analysis!,
                        added: _addedToDiary,
                        onAdd: _addToDiary,
                      ),
                    ],
                    const SizedBox(height: 14),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.lock_outline_rounded,
                          color: AppColors.muted,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.text('privacyNote'),
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 11,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _barcodeView(AppLocalizations l10n, Color accent) {
    if (_barcodeLoading) {
      return Container(
        color: AppColors.surface,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: accent),
              const SizedBox(height: 14),
              Text(
                l10n.text('barcodeLookingUp'),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      );
    }
    if (_barcodeResolved && _analysis != null) {
      return Container(
        color: AppColors.surface,
        padding: const EdgeInsets.all(22),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.inventory_2_outlined, size: 45, color: accent),
              const SizedBox(height: 12),
              Text(
                _analysis!.name,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.text('per100g'),
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }
    return MobileScanner(
      controller: _barcodeController,
      fit: BoxFit.cover,
      onDetect: (capture) {
        for (final barcode in capture.barcodes) {
          final value = barcode.rawValue;
          if (value != null && value.isNotEmpty) {
            _lookupBarcode(value);
            break;
          }
        }
      },
      errorBuilder: (context, error) => Container(
        color: AppColors.surface,
        padding: const EdgeInsets.all(22),
        child: Center(
          child: Text(
            l10n.text('barcodeCameraError'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted),
          ),
        ),
      ),
    );
  }

  Widget _imageView(AppLocalizations l10n, Color accent) {
    if (_loading) {
      return Container(
        color: AppColors.surface,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 42,
                height: 42,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  strokeCap: StrokeCap.round,
                  valueColor: AlwaysStoppedAnimation(accent),
                ),
              ),
              const SizedBox(height: 17),
              Text(
                l10n.text('preparingImage'),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 5),
              Text(
                l10n.text('checkingConnection'),
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }

    final bytes = _imageBytes;
    if (bytes == null) {
      return Container(
        color: AppColors.surface,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 66,
                height: 66,
                decoration: BoxDecoration(
                  color: AppColors.surfaceRaised,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(
                  Icons.center_focus_strong_rounded,
                  color: accent,
                  size: 31,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                l10n.text('cameraEmpty'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 5),
              Text(
                l10n.text('cameraHint'),
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }
    return Image.memory(
      bytes,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      errorBuilder: (_, __, ___) => Container(
        color: AppColors.surface,
        alignment: Alignment.center,
        child: Text(
          l10n.text('imagePreviewError'),
          style: const TextStyle(color: AppColors.muted),
        ),
      ),
    );
  }
}

class _AnalysisCard extends StatelessWidget {
  const _AnalysisCard({
    required this.meal,
    required this.added,
    required this.onAdd,
  });

  final MealNutrition meal;
  final bool added;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final unit = l10n.text('gramUnit');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            meal.name,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          _NutritionLine(
            label: l10n.text('caloriesLabel'),
            value: '${meal.calories} ${l10n.text('kcalUnit')}',
          ),
          const SizedBox(height: 9),
          _NutritionLine(
            label: l10n.text('proteinLabel'),
            value: '${meal.proteinGrams} $unit',
          ),
          const SizedBox(height: 9),
          _NutritionLine(
            label: l10n.text('carbohydratesLabel'),
            value: '${meal.carbohydrateGrams} $unit',
          ),
          const SizedBox(height: 9),
          _NutritionLine(
            label: l10n.text('fatLabel'),
            value: '${meal.fatGrams} $unit',
          ),
          const SizedBox(height: 9),
          _NutritionLine(
            label: l10n.text('sodium'),
            value: '${meal.sodiumMg} ${l10n.text('milligramUnit')}',
          ),
          const SizedBox(height: 9),
          _NutritionLine(
            label: l10n.text('potassium'),
            value: '${meal.potassiumMg} ${l10n.text('milligramUnit')}',
          ),
          const SizedBox(height: 9),
          _NutritionLine(
            label: l10n.text('sugar'),
            value: '${meal.sugarGrams} $unit',
          ),
          const SizedBox(height: 9),
          _NutritionLine(
            label: l10n.text('fiber'),
            value: '${meal.fiberGrams} $unit',
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: added ? null : onAdd,
              icon: Icon(added ? Icons.check_rounded : Icons.add_rounded),
              label: Text(l10n.text(added ? 'addedToDiary' : 'addToDiary')),
            ),
          ),
        ],
      ),
    );
  }
}

class _NutritionLine extends StatelessWidget {
  const _NutritionLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(label, style: const TextStyle(color: AppColors.muted)),
      ),
      Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
    ],
  );
}

class _Notice extends StatelessWidget {
  const _Notice({required this.message, required this.isError});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final color = isError
        ? AppColors.coral
        : Theme.of(context).colorScheme.primary;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: isError ? AppColors.coral : AppColors.line),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isError ? Icons.info_outline_rounded : Icons.check_circle_outline,
            color: color,
            size: 18,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: AppColors.muted, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _MealAnalysisClient {
  const _MealAnalysisClient();

  Future<MealNutrition?> analyze(
    Uint8List imageBytes, {
    required Uri? endpoint,
    required String? accessToken,
  }) async {
    if (endpoint == null || accessToken == null || accessToken.isEmpty) {
      return null;
    }
    final localDevelopmentEndpoint =
        endpoint.scheme == 'http' &&
        const {'localhost', '127.0.0.1', '::1'}.contains(endpoint.host);
    if ((endpoint.scheme != 'https' && !localDevelopmentEndpoint) ||
        endpoint.host.isEmpty ||
        endpoint.userInfo.isNotEmpty ||
        endpoint.hasQuery ||
        endpoint.hasFragment) {
      throw const _InvalidProxyException();
    }
    if (imageBytes.isEmpty || imageBytes.lengthInBytes > _maxImageBytes) {
      throw const _RejectedImageException();
    }

    final client = http.Client();
    try {
      final request = http.MultipartRequest('POST', endpoint)
        ..followRedirects = false
        ..maxRedirects = 0
        ..headers['Accept'] = 'application/json'
        ..headers['Cache-Control'] = 'no-store'
        ..headers['Authorization'] = 'Bearer ${accessToken.trim()}'
        ..files.add(
          http.MultipartFile.fromBytes(
            'image',
            imageBytes,
            filename: 'meal-image',
          ),
        );
      final streamedResponse = await client
          .send(request)
          .timeout(const Duration(seconds: 30));
      if (streamedResponse.statusCode != 200) {
        throw const FormatException('The meal analysis request failed.');
      }
      final responseBytes = await _readBounded(
        streamedResponse.stream,
      ).timeout(const Duration(seconds: 15));
      return _parseMealResponse(responseBytes);
    } finally {
      client.close();
    }
  }

  Future<Uint8List> _readBounded(Stream<List<int>> stream) async {
    final builder = BytesBuilder(copy: false);
    var size = 0;
    await for (final chunk in stream) {
      size += chunk.length;
      if (size > _maxResponseBytes) {
        throw const FormatException('AI response is too large.');
      }
      builder.add(chunk);
    }
    return builder.takeBytes();
  }

  MealNutrition _parseMealResponse(Uint8List body) {
    final decoded = jsonDecode(utf8.decode(body));
    if (decoded is! Map) throw const FormatException('Invalid meal response.');
    final name = decoded['name'];
    if (name is! String ||
        name.trim().isEmpty ||
        name.trim().length > 80 ||
        name.runes.any((rune) => rune < 32 || rune == 127)) {
      throw const FormatException('Invalid meal name.');
    }

    int readNutrition(
      List<String> keys, {
      required int max,
      required bool positive,
      bool optional = false,
    }) {
      Object? raw;
      for (final key in keys) {
        if (decoded.containsKey(key)) {
          raw = decoded[key];
          break;
        }
      }
      if (raw == null && optional) return 0;
      if (raw is! num ||
          !raw.isFinite ||
          raw < (positive ? 1 : 0) ||
          raw > max) {
        throw const FormatException('Invalid nutrition value.');
      }
      return raw.round();
    }

    return MealNutrition(
      name: name.trim(),
      calories: readNutrition(['calories', 'kcal'], max: 5000, positive: true),
      proteinGrams: readNutrition(
        ['proteinGrams', 'protein'],
        max: 1000,
        positive: false,
      ),
      carbohydrateGrams: readNutrition(
        ['carbohydrateGrams', 'carbohydrates'],
        max: 1000,
        positive: false,
      ),
      fatGrams: readNutrition(['fatGrams', 'fat'], max: 1000, positive: false),
      sodiumMg: readNutrition(
        ['sodiumMg', 'sodium'],
        max: 10000,
        positive: false,
        optional: true,
      ),
      potassiumMg: readNutrition(
        ['potassiumMg', 'potassium'],
        max: 15000,
        positive: false,
        optional: true,
      ),
      sugarGrams: readNutrition(
        ['sugarGrams', 'sugar'],
        max: 1000,
        positive: false,
        optional: true,
      ),
      fiberGrams: readNutrition(
        ['fiberGrams', 'fiber'],
        max: 1000,
        positive: false,
        optional: true,
      ),
    );
  }
}

class _RejectedImageException implements Exception {
  const _RejectedImageException();
}

class _InvalidProxyException implements Exception {
  const _InvalidProxyException();
}
