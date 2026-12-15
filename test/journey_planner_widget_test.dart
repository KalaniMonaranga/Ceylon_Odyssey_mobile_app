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
  testWidgets(
    'creates journeys, plans entries and accommodation, adds from destination details, and deletes with confirmation',
    (tester) async {
      final journeyRepository = SharedPreferencesPersonalJourneyRepository(
        store: _MemoryJourneyStore(),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            personalJourneyRepositoryProvider.overrideWithValue(
              journeyRepository,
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

      await tester.tap(find.text('My Trips').last);
      await tester.pumpAndSettle();
      expect(find.text('Start planning your own journey'), findsOneWidget);
      await tester.tap(find.text('Create a journey'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField).first,
        'Coast and Highlands',
      );
      await tester.tap(find.text('Save journey'));
      await tester.pumpAndSettle();
      expect(find.text('Coast and Highlands'), findsOneWidget);
      expect(find.text('Day 1'), findsOneWidget);

      await _addActivity(tester, 'Morning walk');
      await _addActivity(tester, 'Visit tea fields');
      expect(find.text('Morning walk'), findsOneWidget);
      expect(find.text('Visit tea fields'), findsOneWidget);

      await tester.tap(find.text('Add overnight accommodation'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Hotel or accommodation name'),
        'Hillside stay',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Address'),
        'Ella town',
      );
      await tester.tap(find.text('Save note'));
      await tester.pumpAndSettle();
      expect(find.text('Hillside stay'), findsOneWidget);
      expect(find.textContaining('Not a confirmed booking'), findsOneWidget);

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
      expect(find.text('Lion\'s Rock'), findsOneWidget);
      final addJourneyAction = find.widgetWithText(
        FilledButton,
        'Add to a journey',
      );
      await tester.ensureVisible(addJourneyAction);
      await tester.pumpAndSettle();
      await tester.tap(addJourneyAction);
      await tester.pumpAndSettle();
      expect(find.text('Choose a journey and day'), findsOneWidget);
      await tester.tap(find.text('Coast and Highlands'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Add Sigiriya to day 1'));
      await tester.pumpAndSettle();
      expect(find.text('Lion\'s Rock'), findsOneWidget);

      await tester.tap(find.text('My Trips').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Coast and Highlands').last);
      await tester.pumpAndSettle();
      expect(find.text('Sigiriya'), findsOneWidget);
      expect(find.text('Morning walk'), findsOneWidget);
      expect(find.text('Hillside stay'), findsOneWidget);

      await tester.tap(find.byTooltip('Delete journey'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Cancel'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Coast and Highlands'), findsOneWidget);

      await tester.tap(find.byTooltip('Delete journey'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Delete journey'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Start planning your own journey'), findsOneWidget);
    },
  );
}

Future<void> _addActivity(WidgetTester tester, String title) async {
  await tester.tap(find.byTooltip('Add itinerary entry to day 1'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Activity'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextFormField).first, title);
  await tester.tap(find.text('Save itinerary entry'));
  await tester.pumpAndSettle();
}

class _MemoryJourneyStore implements PersonalJourneyStore {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    values.remove(key);
  }
}

class _MemoryFavouriteStore implements FavouriteIdStore {
  List<String>? values;

  @override
  Future<List<String>?> readStringList(String key) async => values;

  @override
  Future<void> writeStringList(String key, List<String> values) async {
    this.values = List<String>.of(values);
  }
}

class _MemoryThemeStore implements ThemeModeStore {
  String? value;

  @override
  Future<String?> read(String key) async => value;

  @override
  Future<void> write(String key, String value) async {
    this.value = value;
  }
}
