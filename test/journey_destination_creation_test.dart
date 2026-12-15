import 'package:ceylon_odyssey/app.dart';
import 'package:ceylon_odyssey/core/theme/theme_preference_repository.dart';
import 'package:ceylon_odyssey/core/theme/theme_preference_view_model.dart';
import 'package:ceylon_odyssey/features/favourites/data/favourites_repository.dart';
import 'package:ceylon_odyssey/features/favourites/viewmodels/favourites_view_model.dart';
import 'package:ceylon_odyssey/features/my_trips/data/personal_journey_repository.dart';
import 'package:ceylon_odyssey/features/my_trips/viewmodels/my_trips_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('creates a journey with the selected destination preselected', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          personalJourneyRepositoryProvider.overrideWithValue(
            SharedPreferencesPersonalJourneyRepository(
              store: _MemoryJourneyStore(),
            ),
          ),
          favouritesRepositoryProvider.overrideWithValue(
            SharedPreferencesFavouritesRepository(
              store: _MemoryFavouriteStore(),
            ),
          ),
          themePreferenceRepositoryProvider.overrideWithValue(
            SharedPreferencesThemePreferenceRepository(
              store: _MemoryThemeStore(),
            ),
          ),
        ],
        child: const CeylonOdysseyApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Home').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Explore destinations'),
      350,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Explore destinations'));
    await tester.pumpAndSettle();
    final sigiriya = find.text('Sigiriya').first;
    await tester.ensureVisible(sigiriya);
    await tester.tap(sigiriya);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to a journey'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create a journey'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Journey name'),
      'Sigiriya visit',
    );
    expect(find.text('Add Sigiriya to this journey'), findsOneWidget);
    await tester.drag(find.byType(ListView).last, const Offset(0, -500));
    await tester.pumpAndSettle();
    final saveButton = find.text('Save journey');
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(find.text('Sigiriya visit'), findsOneWidget);
    expect(find.text('Sigiriya'), findsOneWidget);
  });
}

class _MemoryJourneyStore implements PersonalJourneyStore {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> remove(String key) async => values.remove(key);
}

class _MemoryFavouriteStore implements FavouriteIdStore {
  @override
  Future<List<String>?> readStringList(String key) async => null;

  @override
  Future<void> writeStringList(String key, List<String> values) async {}
}

class _MemoryThemeStore implements ThemeModeStore {
  @override
  Future<String?> read(String key) async => null;

  @override
  Future<void> write(String key, String value) async {}
}
