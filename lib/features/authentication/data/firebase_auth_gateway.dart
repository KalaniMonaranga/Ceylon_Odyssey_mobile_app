import 'package:firebase_auth/firebase_auth.dart';

import 'auth_repository.dart';

class FirebaseAuthGateway implements AuthGateway {
  FirebaseAuthGateway(this._auth);
  final FirebaseAuth _auth;

  AuthUserRecord _record(User user) => AuthUserRecord(
    uid: user.uid,
    email: user.email ?? '',
    displayName: user.displayName ?? '',
    emailVerified: user.emailVerified,
    claims: () async =>
        (await user.getIdTokenResult()).claims ?? <String, dynamic>{},
  );

  User get _currentUser =>
      _auth.currentUser ?? (throw const AuthClientException('no-current-user'));

  Future<T> _call<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseAuthException catch (error) {
      throw AuthClientException(error.code);
    }
  }

  @override
  Stream<AuthUserRecord?> userChanges() =>
      _auth.userChanges().map((user) => user == null ? null : _record(user));
  @override
  Future<AuthUserRecord> createUser(String email, String password) async =>
      _record(
        await _call(
          () async => (await _auth.createUserWithEmailAndPassword(
            email: email,
            password: password,
          )).user!,
        ),
      );
  @override
  Future<AuthUserRecord> signIn(String email, String password) async => _record(
    await _call(
      () async => (await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      )).user!,
    ),
  );
  @override
  Future<void> setDisplayName(String name) async =>
      _call(() => _currentUser.updateDisplayName(name));
  @override
  Future<void> sendVerification() async =>
      _call(_currentUser.sendEmailVerification);
  @override
  Future<void> signOut() => _call(_auth.signOut);
  @override
  Future<void> resetPassword(String email) =>
      _call(() => _auth.sendPasswordResetEmail(email: email));
  @override
  Future<void> resendVerification() async =>
      _call(_currentUser.sendEmailVerification);
  @override
  Future<void> reload() async => _call(_currentUser.reload);
  @override
  Future<void> updateEmail(String email) async =>
      _call(() => _currentUser.verifyBeforeUpdateEmail(email));
}

class UnavailableAuthGateway implements AuthGateway {
  const UnavailableAuthGateway();
  Never _unavailable() =>
      throw const AuthClientException('network-request-failed');
  @override
  Stream<AuthUserRecord?> userChanges() => Stream.value(null);
  @override
  Future<AuthUserRecord> createUser(String email, String password) async =>
      _unavailable();
  @override
  Future<AuthUserRecord> signIn(String email, String password) async =>
      _unavailable();
  @override
  Future<void> setDisplayName(String name) async => _unavailable();
  @override
  Future<void> sendVerification() async => _unavailable();
  @override
  Future<void> signOut() async => _unavailable();
  @override
  Future<void> resetPassword(String email) async => _unavailable();
  @override
  Future<void> resendVerification() async => _unavailable();
  @override
  Future<void> reload() async => _unavailable();
  @override
  Future<void> updateEmail(String email) async => _unavailable();
}
