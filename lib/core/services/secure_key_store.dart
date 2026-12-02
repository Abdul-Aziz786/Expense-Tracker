import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Minimal abstraction over the platform keystore so the key lifecycle can be
/// tested without a device. Production uses Android Keystore/iOS Keychain.
abstract interface class SecureKeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class FlutterSecureKeyValueStore implements SecureKeyValueStore {
  const FlutterSecureKeyValueStore() : _storage = const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// The database encryption key lives in the platform keystore, never in the
/// plaintext database or source.
class SecureKeyStore {
  SecureKeyStore({SecureKeyValueStore? store})
    : _store = store ?? const FlutterSecureKeyValueStore();

  final SecureKeyValueStore _store;

  static const databaseKeyName = 'database_encryption_key';

  Future<String> databaseKey() async {
    final existing = await _store.read(databaseKeyName);
    if (existing != null && existing.isNotEmpty) return existing;

    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    final key = base64Url.encode(bytes);
    await _store.write(databaseKeyName, key);
    return key;
  }

  Future<void> clearDatabaseKey() => _store.delete(databaseKeyName);
}
