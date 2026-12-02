import 'dart:convert';

import 'package:expense_manager/core/services/secure_key_store.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemoryKeystore implements SecureKeyValueStore {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}

void main() {
  test(
    'database key is generated once, 256-bit and reused on later opens',
    () async {
      final keystore = _MemoryKeystore();
      final store = SecureKeyStore(store: keystore);

      final first = await store.databaseKey();
      final second = await store.databaseKey();

      expect(second, first);
      expect(base64Url.decode(first), hasLength(32));
      expect(keystore.values, {SecureKeyStore.databaseKeyName: first});
    },
  );

  test('clearing the key forces a fresh one on the next open', () async {
    final keystore = _MemoryKeystore();
    final store = SecureKeyStore(store: keystore);
    final original = await store.databaseKey();

    await store.clearDatabaseKey();
    expect(keystore.values, isEmpty);

    final replacement = await store.databaseKey();
    expect(replacement, isNot(original));
    expect(base64Url.decode(replacement), hasLength(32));
  });
}
