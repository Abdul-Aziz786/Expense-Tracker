import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

/// The subset of the cloud client needed to mirror a signed-in user's
/// preferences. Kept as an interface so offline/failure behaviour is testable.
abstract interface class CurrencyPreferenceRemote {
  bool get isSignedIn;

  /// Stable id of the signed-in account, used to scope queued offline choices.
  String? get currentUserId;

  Future<String?> fetchCurrencyPreference();

  Future<void> upsertCurrencyPreference(String currencyCode);
}

class SupabaseDataSource implements CurrencyPreferenceRemote {
  SupabaseDataSource(this.client);

  final SupabaseClient client;

  static const pageSize = 500;
  static const userPreferencesTable = 'user_preferences';

  Future<List<Map<String, dynamic>>> fetchSince(
    String table,
    DateTime? since, {
    int offset = 0,
  }) async {
    var query = client.from(table).select();
    if (since != null) {
      query = query.gt('updated_at', since.toUtc().toIso8601String());
    }
    final rows = await query
        .order('updated_at', ascending: true)
        .range(offset, offset + pageSize - 1)
        .timeout(
          const Duration(seconds: 20),
          onTimeout: () => throw TimeoutException(
            'Cloud fetch timed out. Sync will retry when connected.',
          ),
        );
    return rows.map((row) => Map<String, dynamic>.from(row)).toList();
  }

  Future<void> upsert(String table, Map<String, dynamic> row) async {
    await client
        .from(table)
        .upsert(row, onConflict: 'id')
        .timeout(
          const Duration(seconds: 20),
          onTimeout: () => throw TimeoutException(
            'Cloud upload timed out. The change stays in the outbox.',
          ),
        );
  }

  Future<User?> signIn(String email, String password) async {
    final response = await client.auth
        .signInWithPassword(email: email.trim(), password: password)
        .timeout(
          const Duration(seconds: 15),
          onTimeout: () => throw TimeoutException(
            'Sign in timed out. Check your connection and try again.',
          ),
        );
    return response.user;
  }

  Future<User?> signUp(String email, String password) async {
    final response = await client.auth
        .signUp(email: email.trim(), password: password)
        .timeout(
          const Duration(seconds: 15),
          onTimeout: () => throw TimeoutException(
            'Sign up timed out. Check your connection and try again.',
          ),
        );
    // With email confirmation enabled Supabase returns a user but no session.
    // Treating that as a signed-in account would clear guest data and push
    // authenticated-only rows while the client is still anonymous.
    final session = response.session;
    if (session == null || session.user.id != response.user?.id) {
      throw const AuthException(
        'Check your email to confirm your address, then sign in.',
      );
    }
    return response.user;
  }

  Future<void> signOut() => client.auth.signOut();

  @override
  bool get isSignedIn => currentUser != null;

  @override
  String? get currentUserId => currentUser?.id;

  User? get currentUser => client.auth.currentUser;

  /// The display currency chosen by the signed-in user on any device.
  @override
  Future<String?> fetchCurrencyPreference() async {
    final userId = currentUser?.id;
    if (userId == null) return null;
    final row = await client
        .from(userPreferencesTable)
        .select('currency_code')
        .eq('user_id', userId)
        .maybeSingle()
        .timeout(
          const Duration(seconds: 20),
          onTimeout: () => throw TimeoutException(
            'Cloud preference read timed out. Keep the local currency.',
          ),
        );
    return row?['currency_code'] as String?;
  }

  /// One row per user: the last explicit choice wins across devices.
  @override
  Future<void> upsertCurrencyPreference(String currencyCode) async {
    final userId = currentUser?.id;
    if (userId == null) return;
    await client
        .from(userPreferencesTable)
        .upsert({
          'user_id': userId,
          'currency_code': currencyCode,
        }, onConflict: 'user_id')
        .timeout(
          const Duration(seconds: 20),
          onTimeout: () => throw TimeoutException(
            'Cloud preference upload timed out. It will be retried.',
          ),
        );
  }
}
