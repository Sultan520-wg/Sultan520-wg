import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Shared secure settings for the first-party AI endpoints.
abstract final class CoachConnectionStorage {
  static const String _endpointKey = 'coach_proxy_endpoint';
  static const String _tokenKey = 'coach_proxy_token';
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static Future<({Uri endpoint, String accessToken})?> read() async {
    final values = await Future.wait([
      _storage.read(key: _endpointKey),
      _storage.read(key: _tokenKey),
    ]);
    final endpointText = values[0];
    final accessToken = values[1];
    if (endpointText == null || accessToken == null) return null;
    final endpoint = Uri.tryParse(endpointText);
    if (endpoint == null || endpoint.host.isEmpty) return null;
    return (endpoint: endpoint, accessToken: accessToken);
  }

  static Future<void> save(String endpoint, String accessToken) async {
    await _storage.write(key: _endpointKey, value: endpoint);
    await _storage.write(key: _tokenKey, value: accessToken);
  }

  static Future<void> clear() async {
    await _storage.delete(key: _endpointKey);
    await _storage.delete(key: _tokenKey);
  }

  static Uri mealAnalysisEndpoint(Uri coachEndpoint) {
    final path = coachEndpoint.path;
    final coachSuffix = RegExp(r'/coach/?$');
    if (coachSuffix.hasMatch(path)) {
      return coachEndpoint.replace(
        path: path.replaceFirst(coachSuffix, '/meal-analysis'),
        query: null,
        fragment: null,
      );
    }
    final normalizedPath = path.endsWith('/') ? path : '$path/';
    return coachEndpoint.replace(
      path: '${normalizedPath}meal-analysis',
      query: null,
      fragment: null,
    );
  }
}
