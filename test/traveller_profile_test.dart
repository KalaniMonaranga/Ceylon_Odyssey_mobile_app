import 'package:ceylon_odyssey/core/theme/app_theme.dart';
import 'package:ceylon_odyssey/core/theme/theme_preference_repository.dart';
import 'package:ceylon_odyssey/core/theme/theme_preference_view_model.dart';
import 'package:ceylon_odyssey/features/profile/data/traveller_profile_repository.dart';
import 'package:ceylon_odyssey/features/profile/models/traveller_profile.dart';
import 'package:ceylon_odyssey/features/profile/viewmodels/traveller_profile_view_model.dart';
import 'package:ceylon_odyssey/features/profile/views/profile_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('incomplete saved data keeps valid optional profile fields', () {
    final incomplete = TravellerProfile.fromJson({
      'fullName': null,
      'email': 'not-an-email',
      'phoneNumber': '+94 77 123 4567',
      'homeCountry': 'Sri Lanka',
      'introduction': 'I enjoy hiking.',
    });
    expect(incomplete.hasValidRequiredFields, isFalse);
    expect(incomplete.fullName, isEmpty);
    expect(incomplete.phoneNumber, '+94 77 123 4567');
    expect(incomplete.homeCountry, 'Sri Lanka');
    expect(incomplete.introduction, 'I enjoy hiking.');
  });

  test(
    'profile creation, editing and persistence after container recreation',
    () async {
      final repository = SharedPreferencesTravellerProfileRepository(
        store: _MemoryTravellerProfileStore(),
      );
      final initial = ProviderContainer(
        overrides: [
          travellerProfileRepositoryProvider.overrideWithValue(repository),
        ],
      );
      await initial.read(travellerProfileViewModelProvider.future);
      const createdProfile = TravellerProfile(
        fullName: 'Amara Silva',
        email: 'amara@example.com',
        phoneNumber: '+94 77 123 4567',
        homeCountry: 'Sri Lanka',
        introduction: 'I enjoy slow train journeys.',
      );
      await initial
          .read(travellerProfileViewModelProvider.notifier)
          .save(createdProfile);
      const editedProfile = TravellerProfile(
        fullName: 'Amara Perera',
        email: 'amara@example.com',
        phoneNumber: '+94 77 123 4567',
        homeCountry: 'Sri Lanka',
        introduction: 'I enjoy train journeys and wildlife.',
      );
      await initial
          .read(travellerProfileViewModelProvider.notifier)
          .save(editedProfile);
      initial.dispose();

      final restarted = ProviderContainer(
        overrides: [
          travellerProfileRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(restarted.dispose);
      final restored = await restarted.read(
        travellerProfileViewModelProvider.future,
      );
      expect(restored?.fullName, editedProfile.fullName);
      expect(restored?.email, editedProfile.email);
      expect(restored?.introduction, editedProfile.introduction);
      expect(editedProfile.initials, 'AP');
    },
  );

  testWidgets('profile form validates, creates, edits and theme renders', (
    tester,
  ) async {
    final profileRepository = SharedPreferencesTravellerProfileRepository(
      store: _MemoryTravellerProfileStore(),
    );
    final themeRepository = SharedPreferencesThemePreferenceRepository(
      store: _MemoryThemeModeStore(),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          travellerProfileRepositoryProvider.overrideWithValue(
            profileRepository,
          ),
          themePreferenceRepositoryProvider.overrideWithValue(themeRepository),
        ],
        child: const _ThemeHarness(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your full name.'), findsOneWidget);
    expect(find.text('Enter a valid email address.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'Amara Silva');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'amara@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(2), '+94 77 123 4567');
    final country = find.byType(TextFormField).at(3);
    await tester.ensureVisible(country);
    await tester.tap(country);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Sri Lanka');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sri Lanka').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(6),
      'I love discovering new places.',
    );
    await tester.enterText(find.byType(TextFormField).at(2), '-------');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();
    expect(
      find.text('Enter a valid international number with + code.'),
      findsOneWidget,
    );
    await tester.enterText(
      find.byType(TextFormField).at(2),
      '+94 (77) 123-4567',
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();
    expect(find.text('Amara Silva'), findsOneWidget);
    expect(find.text('AS'), findsOneWidget);

    await tester.tap(find.byTooltip('Edit profile'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Amara Perera');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();
    expect(find.text('Amara Perera'), findsOneWidget);
    expect(find.text('AP'), findsOneWidget);

    await tester.drag(find.byType(ListView).first, const Offset(0, 900));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Dark'));
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(ProfileScreen))).brightness,
      Brightness.dark,
    );
    await tester.ensureVisible(find.text('Light'));
    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(ProfileScreen))).brightness,
      Brightness.light,
    );
    await tester.ensureVisible(find.text('System'));
    await tester.tap(find.text('System'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Reset profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset profile'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Cancel'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Amara Perera'), findsOneWidget);
    await tester.ensureVisible(find.text('Reset profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset profile'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Reset profile'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Create your traveller profile'), findsOneWidget);
  });

  testWidgets('malformed saved data can be cleared and recreated', (
    tester,
  ) async {
    final profileStore = _MemoryTravellerProfileStore(value: '{bad json');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          travellerProfileRepositoryProvider.overrideWithValue(
            SharedPreferencesTravellerProfileRepository(store: profileStore),
          ),
          themePreferenceRepositoryProvider.overrideWithValue(
            SharedPreferencesThemePreferenceRepository(
              store: _MemoryThemeModeStore(),
            ),
          ),
        ],
        child: const _ThemeHarness(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Profile could not be loaded'), findsOneWidget);

    await tester.drag(find.byType(ListView).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Clear saved profile and start over'));
    await tester.tap(find.text('Clear saved profile and start over'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Cancel'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Profile could not be loaded'), findsOneWidget);

    await tester.ensureVisible(find.text('Clear saved profile and start over'));
    await tester.tap(find.text('Clear saved profile and start over'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Clear profile'),
      ),
    );
    await tester.pumpAndSettle();
    expect(profileStore.value, isNull);
    expect(find.text('Create your traveller profile'), findsOneWidget);
  });

  testWidgets('profile storage write errors are reported and retryable', (
    tester,
  ) async {
    final profileStore = _MemoryTravellerProfileStore()..failWrites = true;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          travellerProfileRepositoryProvider.overrideWithValue(
            SharedPreferencesTravellerProfileRepository(store: profileStore),
          ),
          themePreferenceRepositoryProvider.overrideWithValue(
            SharedPreferencesThemePreferenceRepository(
              store: _MemoryThemeModeStore(),
            ),
          ),
        ],
        child: const _ThemeHarness(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Amara Silva');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'amara@example.com',
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();
    expect(
      find.text('Profile could not be saved. Please try again.'),
      findsOneWidget,
    );
    expect(find.text('Create your traveller profile'), findsOneWidget);

    profileStore.failWrites = false;
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();
    expect(find.text('Amara Silva'), findsOneWidget);
  });
}

class _ThemeHarness extends ConsumerWidget {
  const _ThemeHarness();

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp(
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode:
        ref.watch(themePreferenceViewModelProvider).asData?.value ??
        ThemeMode.system,
    home: const ProfileScreen(),
  );
}

class _MemoryTravellerProfileStore implements TravellerProfileStore {
  _MemoryTravellerProfileStore({this.value});

  String? value;
  bool failWrites = false;

  @override
  Future<String?> read(String key) async => value;

  @override
  Future<void> write(String key, String value) async {
    if (failWrites) throw StateError('Simulated storage write failure.');
    this.value = value;
  }

  @override
  Future<void> remove(String key) async {
    value = null;
  }
}

class _MemoryThemeModeStore implements ThemeModeStore {
  String? value;

  @override
  Future<String?> read(String key) async => value;

  @override
  Future<void> write(String key, String value) async {
    this.value = value;
  }
}
