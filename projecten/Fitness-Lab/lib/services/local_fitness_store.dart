import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Small offline-first store for the user's local fitness diary.
///
/// The payload is bounded before it is decoded and callers validate every field
/// before applying it to the live app state. Platform secure storage encrypts
/// this small local diary payload at rest.
class LocalFitnessStore {
  static const _storageKey = 'calibre_fitness_state_v1';
  static const _maximumPayloadLength = 1024 * 1024;
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  Future<Map<String, dynamic>?> read() async {
    try {
      final encoded = await _storage.read(key: _storageKey);
      if (encoded == null || encoded.length > _maximumPayloadLength) {
        return null;
      }
      final decoded = jsonDecode(encoded);
      if (decoded is! Map) return null;
      return Map<String, dynamic>.from(decoded);
    } catch (_) {
      return null;
    }
  }

  Future<void> write(Map<String, Object?> state) async {
    try {
      final encoded = jsonEncode(state);
      if (encoded.length > _maximumPayloadLength) return;
      await _storage.write(key: _storageKey, value: encoded);
    } catch (_) {
      // Storage can be unavailable in private browsing or on a locked device.
      // The in-memory session continues to work in that case.
    }
  }

  Future<void> clear() async {
    try {
      await _storage.delete(key: _storageKey);
    } catch (_) {
      // A failed local clear is intentionally not allowed to crash the app.
    }
  }
}
