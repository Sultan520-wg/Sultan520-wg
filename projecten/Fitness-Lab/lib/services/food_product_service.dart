import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../models/nutrition_targets.dart';

/// Barcode lookup client for Open Food Facts. Reads only the product fields
/// needed for a nutrition label and caps both the response and request time.
class FoodProductService {
  const FoodProductService({http.Client? client}) : _client = client;

  final http.Client? _client;

  Future<MealNutrition> lookupBarcode(
    String rawBarcode, {
    required String unnamedProductLabel,
  }) async {
    final barcode = rawBarcode.trim();
    if (!RegExp(r'^\d{8,14}$').hasMatch(barcode)) {
      throw const FormatException('Invalid barcode.');
    }

    final uri = Uri.https(
      'world.openfoodfacts.org',
      '/api/v3/product/$barcode',
      {'fields': 'product_name,product_name_en,nutriments'},
    );
    final request = http.Request('GET', uri)
      ..followRedirects = false
      ..maxRedirects = 0
      ..headers['Accept'] = 'application/json'
      ..headers['User-Agent'] = 'CalibreFitness/1.0';
    final client = _client ?? http.Client();
    late final Uint8List body;
    late final int statusCode;
    try {
      final response = await client
          .send(request)
          .timeout(const Duration(seconds: 9));
      statusCode = response.statusCode;
      final buffer = BytesBuilder(copy: false);
      var received = 0;
      await for (final chunk in response.stream.timeout(
        const Duration(seconds: 5),
      )) {
        received += chunk.length;
        if (received > 256 * 1024) {
          throw const FormatException('Response too large.');
        }
        buffer.add(chunk);
      }
      body = buffer.takeBytes();
    } finally {
      if (_client == null) client.close();
    }
    if (statusCode != 200) {
      throw const FormatException('Product lookup failed.');
    }

    final decoded = jsonDecode(utf8.decode(body));
    if (decoded is! Map<String, dynamic> ||
        (decoded['status'] != 'success' &&
            decoded['status'] != 'success_with_errors')) {
      throw const FormatException('Product not found.');
    }
    final product = decoded['product'];
    if (product is! Map<String, dynamic>) {
      throw const FormatException('Invalid product data.');
    }
    final nutrients = product['nutriments'];
    if (nutrients is! Map<String, dynamic>) {
      throw const FormatException('Missing nutrition data.');
    }

    final kcal =
        _number(nutrients['energy-kcal_100g']) ??
        ((_number(nutrients['energy_100g']) ?? 0) / 4.184);
    final name =
        _safeName(product['product_name_en']) ??
        _safeName(product['product_name']) ??
        '$unnamedProductLabel $barcode';
    if (kcal <= 0 || kcal > 1000) {
      throw const FormatException('Missing nutrition data.');
    }
    return MealNutrition(
      name: '$name · 100 g',
      calories: kcal.round(),
      proteinGrams: _bounded(nutrients['proteins_100g'], 1000),
      carbohydrateGrams: _bounded(nutrients['carbohydrates_100g'], 1000),
      fatGrams: _bounded(nutrients['fat_100g'], 1000),
      sodiumMg: _bounded(nutrients['sodium_100g'], 10) * 1000,
      potassiumMg: _bounded(nutrients['potassium_100g'], 15) * 1000,
      sugarGrams: _bounded(nutrients['sugars_100g'], 1000),
      fiberGrams: _bounded(nutrients['fiber_100g'], 1000),
    );
  }

  static String? _safeName(Object? raw) {
    if (raw is! String) return null;
    final name = raw.trim();
    if (name.isEmpty ||
        name.length > 70 ||
        name.runes.any((rune) => rune < 32 || rune == 127)) {
      return null;
    }
    return name;
  }

  static double? _number(Object? raw) {
    if (raw is! num) return null;
    final value = raw.toDouble();
    return value.isFinite && value >= 0 ? value : null;
  }

  static int _bounded(Object? raw, double max) {
    final value = _number(raw) ?? 0;
    return value.clamp(0, max).round();
  }
}
