import '../../../core/firestore_database.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/auth_repository.dart';
import '../data/firebase_auth_gateway.dart';
import '../models/auth_account.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final gateway = Firebase.apps.isEmpty
      ? const UnavailableAuthGateway()
      : FirebaseAuthGateway(
          FirebaseAuth.instanceFor(app: ref.watch(firestoreProvider).app),
        );
  return FirebaseAuthRepository(gateway);
});

final authSessionProvider = StreamProvider<AuthAccount?>(
  (ref) => ref.watch(authRepositoryProvider).watchSession(),
);

final authRoleProvider = Provider<AuthRole>((ref) {
  final session = ref.watch(authSessionProvider);
  if (session.isLoading || session.hasError) return AuthRole.unresolved;
  return session.asData?.value?.role ?? AuthRole.guest;
});

final authViewModelProvider =
    NotifierProvider<AuthViewModel, AuthOperationState>(AuthViewModel.new);

class AuthOperationState {
  const AuthOperationState({
    this.isLoading = false,
    this.message,
    this.isError = false,
    this.succeeded = false,
  });
  final bool isLoading;
  final String? message;
  final bool isError;
  final bool succeeded;
}

class AuthViewModel extends Notifier<AuthOperationState> {
  @override
  AuthOperationState build() => const AuthOperationState();

  void showMessage(String message, {bool isError = false}) {
    state = AuthOperationState(message: message, isError: isError);
  }

  Future<T?> run<T>(
    Future<T> Function(AuthRepository repository) action, {
    String? successMessage,
    bool genericRecoveryMessage = false,
  }) async {
    state = const AuthOperationState(isLoading: true);
    try {
      final result = await action(ref.read(authRepositoryProvider));
      state = AuthOperationState(
        isLoading: false,
        message: genericRecoveryMessage
            ? 'If an account with that address exists, instructions will be sent.'
            : successMessage,
        succeeded: true,
      );
      return result;
    } on AuthOperationException catch (error) {
      state = AuthOperationState(
        isLoading: false,
        message: error.message,
        isError: true,
      );
      return null;
    } catch (_) {
      state = const AuthOperationState(
        isLoading: false,
        message: 'The request could not be completed. Please try again.',
        isError: true,
      );
      return null;
    }
  }
}

Future<T?> runAuthAction<T>(
  WidgetRef ref,
  Future<T> Function(AuthRepository) action, {
  String? successMessage,
  bool genericRecoveryMessage = false,
}) => ref
    .read(authViewModelProvider.notifier)
    .run(
      action,
      successMessage: successMessage,
      genericRecoveryMessage: genericRecoveryMessage,
    );
