import '../models/auth_account.dart';

abstract interface class AuthRepository {
  Stream<AuthAccount?> watchSession();
  Future<RegistrationOutcome> register({
    required String name,
    required String email,
    required String password,
  });
  Future<AuthAccount> signIn({required String email, required String password});
  Future<void> signOut();
  Future<void> sendPasswordReset(String email);
  Future<void> resendVerification();
  Future<void> reloadCurrentUser();
  Future<void> updateDisplayName(String name);
  Future<void> updateEmail(String email);
}

class AuthUserRecord {
  const AuthUserRecord({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.emailVerified,
    required this.claims,
  });
  final String uid;
  final String email;
  final String displayName;
  final bool emailVerified;
  final Future<Map<String, dynamic>> Function() claims;
}

abstract interface class AuthGateway {
  Stream<AuthUserRecord?> userChanges();
  Future<AuthUserRecord> createUser(String email, String password);
  Future<AuthUserRecord> signIn(String email, String password);
  Future<void> setDisplayName(String name);
  Future<void> sendVerification();
  Future<void> signOut();
  Future<void> resetPassword(String email);
  Future<void> resendVerification();
  Future<void> reload();
  Future<void> updateEmail(String email);
}

class AuthClientException implements Exception {
  const AuthClientException(this.code);
  final String code;
}

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._gateway);
  final AuthGateway _gateway;

  @override
  Stream<AuthAccount?> watchSession() => _gateway.userChanges().asyncMap(
    (user) async => user == null ? null : _account(user),
  );

  Future<AuthAccount> _account(AuthUserRecord user) async {
    var role = AuthRole.customer;
    try {
      final claims = await user.claims();
      if (!user.emailVerified && claims['admin'] == true) {
        role = AuthRole.unresolved;
      } else if (claims['admin'] == true) {
        role = AuthRole.admin;
      }
    } catch (_) {
      role = AuthRole.unresolved;
    }
    return AuthAccount(
      uid: user.uid,
      email: user.email,
      displayName: user.displayName,
      emailVerified: user.emailVerified,
      role: role,
    );
  }

  @override
  Future<RegistrationOutcome> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      await _gateway.createUser(email.trim(), password);
      var displayNameSaved = true;
      try {
        await _gateway.setDisplayName(name.trim());
      } catch (_) {
        displayNameSaved = false;
      }
      var sent = true;
      try {
        await _gateway.sendVerification();
      } catch (_) {
        sent = false;
      }
      return RegistrationOutcome(
        verificationEmailSent: sent,
        displayNameSaved: displayNameSaved,
      );
    } on AuthClientException catch (error) {
      throw AuthOperationException(_message(error.code, registration: true));
    } on AuthOperationException {
      rethrow;
    } catch (_) {
      throw const AuthOperationException(
        'Account creation could not be completed. Check your connection and try again.',
      );
    }
  }

  @override
  Future<AuthAccount> signIn({
    required String email,
    required String password,
  }) async {
    try {
      return await _account(await _gateway.signIn(email.trim(), password));
    } on AuthClientException catch (error) {
      throw AuthOperationException(_message(error.code));
    } catch (_) {
      throw const AuthOperationException(
        'Sign in could not be completed. Check your connection and try again.',
      );
    }
  }

  @override
  Future<void> signOut() async => _run(_gateway.signOut);

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _gateway.resetPassword(email.trim());
    } on AuthClientException catch (error) {
      if (error.code == 'user-not-found') return;
      throw AuthOperationException(_message(error.code));
    } catch (_) {
      throw const AuthOperationException(
        'The request could not be completed. Check your connection and try again.',
      );
    }
  }

  @override
  Future<void> resendVerification() => _run(_gateway.resendVerification);
  @override
  Future<void> reloadCurrentUser() => _run(_gateway.reload);
  @override
  Future<void> updateDisplayName(String name) =>
      _run(() => _gateway.setDisplayName(name.trim()));
  @override
  Future<void> updateEmail(String email) =>
      _run(() => _gateway.updateEmail(email.trim()));

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } on AuthClientException catch (error) {
      throw AuthOperationException(_message(error.code));
    } catch (_) {
      throw const AuthOperationException(
        'This request could not be completed. Check your connection and try again.',
      );
    }
  }

  String _message(String code, {bool registration = false}) => switch (code) {
    'email-already-in-use' =>
      'An account already uses this email address. Try signing in instead.',
    'weak-password' => 'Choose a stronger password with at least 6 characters.',
    'invalid-email' => 'Enter a valid email address.',
    'wrong-password' ||
    'user-not-found' ||
    'invalid-credential' => 'Email or password is incorrect.',
    'network-request-failed' =>
      'No network connection. Check your connection and try again.',
    'requires-recent-login' =>
      'For your security, sign in again before changing this information.',
    'too-many-requests' => 'Too many attempts. Wait a while and try again.',
    'no-current-user' => 'Sign in again to continue with this account action.',
    _ =>
      registration
          ? 'Account creation could not be completed. Please try again.'
          : 'The request could not be completed. Please try again.',
  };
}
