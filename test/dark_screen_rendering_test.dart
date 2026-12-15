import 'package:ceylon_odyssey/app.dart';
import 'package:ceylon_odyssey/core/theme/app_theme.dart';
import 'package:ceylon_odyssey/core/theme/theme_preference_repository.dart';
import 'package:ceylon_odyssey/core/theme/theme_preference_view_model.dart';
import 'package:ceylon_odyssey/features/destinations/views/destination_details_screen.dart';
import 'package:ceylon_odyssey/features/destinations/views/explore_screen.dart';
import 'package:ceylon_odyssey/features/favourites/data/favourites_repository.dart';
import 'package:ceylon_odyssey/features/favourites/viewmodels/favourites_view_model.dart';
import 'package:ceylon_odyssey/features/favourites/views/favourites_screen.dart';
import 'package:ceylon_odyssey/features/home/views/home_screen.dart';
import 'package:ceylon_odyssey/features/my_trips/data/personal_journey_repository.dart';
import 'package:ceylon_odyssey/features/my_trips/viewmodels/my_trips_view_model.dart';
import 'package:ceylon_odyssey/features/my_trips/views/my_trips_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('dark theme renders on Home, Explore, details and Favourites', (
    tester,
  ) async {
    final themeRepository = SharedPreferencesThemePreferenceRepository(
      store: _MemoryThemeModeStore('dark'),
    );
    final favouritesRepository = SharedPreferencesFavouritesRepository(
      store: _MemoryFavouriteIdStore(),
    );
    final container = ProviderContainer(
      overrides: [
        themePreferenceRepositoryProvider.overrideWithValue(themeRepository),
        favouritesRepositoryProvider.overrideWithValue(favouritesRepository),
        personalJourneyRepositoryProvider.overrideWithValue(
          SharedPreferencesPersonalJourneyRepository(
            store: _MemoryJourneyStore(),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const CeylonOdysseyApp(),
      ),
    );
    await tester.pumpAndSettle();
    _expectDarkTheme(tester, find.byType(HomeScreen));

    await tester.tap(find.text('Home').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Explore destinations'),
      350,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Explore destinations'));
    await tester.pumpAndSettle();
    _expectDarkTheme(tester, find.byType(ExploreScreen));

    final ella = find.text('Ella').first;
    await tester.ensureVisible(ella);
    await tester.tap(ella);
    await tester.pumpAndSettle();
    _expectDarkTheme(tester, find.byType(DestinationDetailsScreen));

    await tester.tap(find.byTooltip('Back to Explore'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saved').last);
    await tester.pumpAndSettle();
    _expectDarkTheme(tester, find.byType(FavouritesScreen));
    expect(find.text('Your island list starts here'), findsOneWidget);

    await tester.tap(find.text('My Trips').last);
    await tester.pumpAndSettle();
    _expectDarkTheme(tester, find.byType(MyTripsScreen));
    expect(find.text('Start planning your own journey'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

void _expectDarkTheme(WidgetTester tester, Finder screen) {
  expect(screen, findsOneWidget);
  expect(Theme.of(tester.element(screen)).brightness, Brightness.dark);
  expect(
    Theme.of(tester.element(screen)).scaffoldBackgroundColor,
    AppTheme.dark.scaffoldBackgroundColor,
  );
}

class _MemoryThemeModeStore implements ThemeModeStore {
  _MemoryThemeModeStore(this.value);

  String? value;

  @override
  Future<String?> read(String key) async => value;

  @override
  Future<void> write(String key, String value) async {
    this.value = value;
  }
}

class _MemoryFavouriteIdStore implements FavouriteIdStore {
  List<String>? values;

  @override
  Future<List<String>?> readStringList(String key) async => values;

  @override
  Future<void> writeStringList(String key, List<String> values) async {
    this.values = List<String>.of(values);
  }
}

class _MemoryJourneyStore implements PersonalJourneyStore {
  @override
  Future<String?> read(String key) async => null;

  @override
  Future<void> write(String key, String value) async {}

  @override
  Future<void> remove(String key) async {}
}
