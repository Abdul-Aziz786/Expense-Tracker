import 'package:expense_manager/data/remote/supabase_data_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MockSupabaseClient extends Mock implements SupabaseClient {}

class MockGoTrueClient extends Mock implements GoTrueClient {}

void main() {
  late MockSupabaseClient client;
  late MockGoTrueClient auth;
  late SupabaseDataSource remote;
  late User user;

  setUp(() {
    client = MockSupabaseClient();
    auth = MockGoTrueClient();
    remote = SupabaseDataSource(client);
    user = User.fromJson(<String, dynamic>{
      'id': 'user-id',
      'email': 'new@example.com',
    })!;
    when(() => client.auth).thenReturn(auth);
  });

  test('Sign Up Without Session Is Rejected', () async {
    when(
      () => auth.signUp(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) async => AuthResponse(user: user));

    await expectLater(
      remote.signUp('new@example.com', 'password'),
      throwsA(isA<AuthException>()),
    );
  });

  test('Sign Up With Session Returns User', () async {
    final session = Session(
      accessToken: 'access-token',
      tokenType: 'bearer',
      user: user,
    );
    when(
      () => auth.signUp(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) async => AuthResponse(session: session, user: user));

    expect(await remote.signUp('new@example.com', 'password'), user);
  });
}
