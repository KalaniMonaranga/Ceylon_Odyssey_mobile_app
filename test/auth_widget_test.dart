import 'package:ceylon_odyssey/features/authentication/data/auth_repository.dart';
import 'package:ceylon_odyssey/features/authentication/models/auth_account.dart';
import 'package:ceylon_odyssey/features/authentication/viewmodels/auth_providers.dart';
import 'package:ceylon_odyssey/features/authentication/views/auth_screens.dart';
import 'package:ceylon_odyssey/core/theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'registration validates confirmation and is keyboard-scrollable',
    (tester) async {
      tester.view.physicalSize = const Size(400, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: RegistrationScreen())),
      );
      await tester.enterText(find.byType(TextFormField).at(0), 'Test Person');
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'test@example.com',
      );
      await tester.enterText(find.byType(TextFormField).at(2), 'secret12');
      await tester.enterText(find.byType(TextFormField).at(3), 'different');
      await tester.ensureVisible(find.text('Register'));
      await tester.tap(find.text('Register'));
      await tester.pumpAndSettle();
      expect(find.text('Passwords do not match.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('login validates email and password before calling repository', (
    tester,
  ) async {
    final repo = _FakeRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(repo)],
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(repo.signIns, 0);
  });

  testWidgets('authentication screen follows light and dark themes', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          key: const ValueKey('dark'),
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.dark,
          home: const LoginScreen(),
        ),
      ),
    );
    expect(
      Theme.of(tester.element(find.byType(LoginScreen))).brightness,
      Brightness.dark,
    );
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          key: const ValueKey('light'),
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.light,
          home: const LoginScreen(),
        ),
      ),
    );
    expect(
      Theme.of(tester.element(find.byType(LoginScreen))).brightness,
      Brightness.light,
    );
    expect(tester.takeException(), isNull);
  });
}

class _FakeRepository implements AuthRepository {
  int signIns = 0;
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
  }) async {
    signIns++;
    return AuthAccount(
      uid: '1',
      email: email,
      displayName: '',
      emailVerified: true,
      role: AuthRole.customer,
    );
  }

  @override
  Future<void> signOut() async {}
  @override
  Future<void> sendPasswordReset(String email) async {}
  @override
  Future<void> resendVerification() async {}
  @override
  Future<void> reloadCurrentUser() async {}
  @override
  Future<void> updateDisplayName(String name) async {}
  @override
  Future<void> updateEmail(String email) async {}
}
