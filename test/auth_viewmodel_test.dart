import 'dart:async';

import 'package:ceylon_odyssey/features/authentication/data/auth_repository.dart';
import 'package:ceylon_odyssey/features/authentication/models/auth_account.dart';
import 'package:ceylon_odyssey/features/authentication/viewmodels/auth_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('viewmodel reports repository confirmation and safe errors', () async {
    final repository = _FakeRepository();
    final container = ProviderContainer(
      overrides: [authRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    final viewModel = container.read(authViewModelProvider.notifier);
    await viewModel.run<void>(
      (repo) => repo.sendPasswordReset('traveller@example.com'),
      genericRecoveryMessage: true,
    );
    expect(container.read(authViewModelProvider).isLoading, isFalse);
    expect(
      container.read(authViewModelProvider).message,
      'If an account with that address exists, instructions will be sent.',
    );
    repository.fail = true;
    await viewModel.run<void>((repo) => repo.signOut());
    expect(container.read(authViewModelProvider).isError, isTrue);
    expect(container.read(authViewModelProvider).message, 'Please try again.');
  });

  test('guest sessions resolve to guest role', () async {
    final container = ProviderContainer(
      overrides: [authRepositoryProvider.overrideWithValue(_FakeRepository())],
    );
    addTearDown(container.dispose);
    final sessionReady = Completer<void>();
    final subscription = container.listen(authSessionProvider, (_, next) {
      if (next.hasValue && !sessionReady.isCompleted) sessionReady.complete();
    });
    addTearDown(subscription.close);
    await sessionReady.future;
    expect(container.read(authRoleProvider), AuthRole.guest);
  });
}

class _FakeRepository implements AuthRepository {
  bool fail = false;
  void _throwIfRequested() {
    if (fail) throw const AuthOperationException('Please try again.');
  }

  @override
  Stream<AuthAccount?> watchSession() => Stream.value(null);
  @override
  Future<RegistrationOutcome> register({
    required String name,
    required String email,
    required String password,
  }) async => const RegistrationOutcome(verificationEmailSent: true);
  @override
  Future<AuthAccount> signIn({
    required String email,
    required String password,
  }) async => const AuthAccount(
    uid: 'uid',
    email: 'traveller@example.com',
    displayName: '',
    emailVerified: true,
    role: AuthRole.customer,
  );
  @override
  Future<void> signOut() async => _throwIfRequested();
  @override
  Future<void> sendPasswordReset(String email) async => _throwIfRequested();
  @override
  Future<void> resendVerification() async => _throwIfRequested();
  @override
  Future<void> reloadCurrentUser() async => _throwIfRequested();
  @override
  Future<void> updateDisplayName(String name) async => _throwIfRequested();
  @override
  Future<void> updateEmail(String email) async => _throwIfRequested();
}
