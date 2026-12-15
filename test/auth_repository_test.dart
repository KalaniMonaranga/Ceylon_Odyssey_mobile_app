import 'dart:async';

import 'package:ceylon_odyssey/features/authentication/data/auth_repository.dart';
import 'package:ceylon_odyssey/features/authentication/models/auth_account.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late _FakeGateway gateway;
  late FirebaseAuthRepository repository;

  setUp(() {
    gateway = _FakeGateway();
    repository = FirebaseAuthRepository(gateway);
  });

  test(
    'resolves only verified accounts with trusted admin claims as admin',
    () async {
      final account = await repository.watchSession().first;
      expect(account?.role, AuthRole.admin);
      expect(account?.canAccessAdmin, isTrue);
      gateway.user = _user(verified: false, admin: true);
      expect((await repository.watchSession().first)?.canAccessAdmin, isFalse);
      gateway.user = _user(claimError: true);
      expect(
        (await repository.watchSession().first)?.role,
        AuthRole.unresolved,
      );
    },
  );

  test(
    'registration stores display name and reports verification send status',
    () async {
      final outcome = await repository.register(
        name: 'A Traveller',
        email: 'a@example.com',
        password: 'secret1',
      );
      expect(gateway.name, 'A Traveller');
      expect(outcome.verificationEmailSent, isTrue);
      gateway.failVerification = true;
      expect(
        (await repository.register(
          name: 'Another',
          email: 'b@example.com',
          password: 'secret1',
        )).verificationEmailSent,
        isFalse,
      );
    },
  );

  test('password reset response does not reveal missing accounts', () async {
    gateway.resetThrowsNotFound = true;
    await expectLater(
      repository.sendPasswordReset('unknown@example.com'),
      completes,
    );
  });

  test('invalid credentials use a generic message', () async {
    gateway.signInFailure = 'user-not-found';
    await expectLater(
      repository.signIn(email: 'a@example.com', password: 'x'),
      throwsA(
        isA<AuthOperationException>().having(
          (e) => e.message,
          'message',
          'Email or password is incorrect.',
        ),
      ),
    );
  });

  test('duplicate email receives a specific but safe registration message', () async {
    gateway.createFailure = 'email-already-in-use';
    await expectLater(
      repository.register(
        name: 'A Traveller',
        email: 'a@example.com',
        password: 'secret1',
      ),
      throwsA(
        isA<AuthOperationException>().having(
          (error) => error.message,
          'message',
          'An account already uses this email address. Try signing in instead.',
        ),
      ),
    );
  });
}

AuthUserRecord _user({
  bool verified = true,
  bool admin = false,
  bool claimError = false,
}) => AuthUserRecord(
  uid: 'uid',
  email: 'person@example.com',
  displayName: 'Traveller',
  emailVerified: verified,
  claims: () async {
    if (claimError) throw StateError('network');
    return {'admin': admin};
  },
);

class _FakeGateway implements AuthGateway {
  final _changes = StreamController<AuthUserRecord?>.broadcast();
  AuthUserRecord? user = _user(admin: true);
  String? name;
  String? signInFailure;
  String? createFailure;
  bool failVerification = false;
  bool resetThrowsNotFound = false;
  @override
  Stream<AuthUserRecord?> userChanges() =>
      Stream<AuthUserRecord?>.multi((controller) {
        controller.add(user);
        final sub = _changes.stream.listen(controller.add);
        controller.onCancel = sub.cancel;
      });
  @override
  Future<AuthUserRecord> createUser(String email, String password) async {
    if (createFailure != null) throw AuthClientException(createFailure!);
    return user = _user();
  }

  @override
  Future<AuthUserRecord> signIn(String email, String password) async {
    if (signInFailure != null) throw AuthClientException(signInFailure!);
    return user!;
  }

  @override
  Future<void> setDisplayName(String value) async {
    name = value;
  }

  @override
  Future<void> sendVerification() async {
    if (failVerification) throw StateError('offline');
  }

  @override
  Future<void> signOut() async {
    user = null;
  }

  @override
  Future<void> resetPassword(String email) async {
    if (resetThrowsNotFound) throw const AuthClientException('user-not-found');
  }

  @override
  Future<void> resendVerification() async {}
  @override
  Future<void> reload() async {}
  @override
  Future<void> updateEmail(String email) async {}
}
