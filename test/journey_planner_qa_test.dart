import 'package:ceylon_odyssey/app.dart';
import 'package:ceylon_odyssey/core/theme/theme_preference_repository.dart';
import 'package:ceylon_odyssey/core/theme/theme_preference_view_model.dart';
import 'package:ceylon_odyssey/features/favourites/data/favourites_repository.dart';
import 'package:ceylon_odyssey/features/favourites/viewmodels/favourites_view_model.dart';
import 'package:ceylon_odyssey/features/my_trips/data/personal_journey_repository.dart';
import 'package:ceylon_odyssey/features/my_trips/models/personal_journey.dart';
import 'package:ceylon_odyssey/features/my_trips/viewmodels/my_trips_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('shortening prompts before removing planned days', (
    tester,
  ) async {
    final fixture = await _mountJourney(
      tester,
      _journey(includeDayThree: true),
    );
    await _openJourneyEditor(tester);

    await _chooseEndDate(tester, 11);
    await tester.tap(find.text('Save journey'));
    await tester.pumpAndSettle();
    expect(find.text('Remove itinerary days?'), findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.text('Remove itinerary days?'), findsNothing);

    await tester.tap(find.text('Save journey'));
    await tester.pumpAndSettle();
    expect(find.text('Remove itinerary days?'), findsOneWidget);
    await tester.tap(find.text('Remove those days'));
    await tester.pumpAndSettle();

    expect(find.text('Day 3'), findsNothing);
    expect(find.text('Day three plan'), findsNothing);
    final saved = (await fixture.repository.loadJourneys()).single;
    expect(saved.days, hasLength(2));
    expect(saved.days.first.entries.map((entry) => entry.title), [
      'First plan',
      'Second plan',
      'Third plan',
    ]);
  });

  testWidgets(
    'edits and removes entries, reorders them, and edits/removes accommodation',
    (tester) async {
      final fixture = await _mountJourney(tester, _journey());
      await _openJourneyDetails(tester);

      await tester.tap(find.byTooltip('Entry actions').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Activity title'),
        'Edited first plan',
      );
      await tester.tap(find.text('Save itinerary entry'));
      await tester.pumpAndSettle();
      expect(find.text('Edited first plan'), findsOneWidget);

      final firstDragHandle = tester.getCenter(
        find.byIcon(Icons.drag_indicator).first,
      );
      final thirdEntry = tester.getCenter(find.text('Third plan'));
      final reorderGesture = await tester.startGesture(firstDragHandle);
      await tester.pump(kLongPressTimeout);
      await reorderGesture.moveTo(thirdEntry + const Offset(0, 50));
      await tester.pump();
      await reorderGesture.up();
      await tester.pumpAndSettle();
      expect(find.text('Edited first plan'), findsOneWidget);
      final updated = (await fixture.repository.loadJourneys()).single;
      final reordered = updated.days.first.entries
          .map((entry) => entry.title)
          .toList();
      expect(
        reordered,
        isNot(['Edited first plan', 'Second plan', 'Third plan']),
      );
      expect(reordered.toSet(), {
        'Edited first plan',
        'Second plan',
        'Third plan',
      });
      expect(find.text('Third plan'), findsOneWidget);

      final editedFirstIndex = reordered.indexOf('Edited first plan');
      await tester.tap(find.byTooltip('Entry actions').at(editedFirstIndex));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Remove'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Edited first plan'), findsNothing);

      await tester.tap(find.byTooltip('Accommodation actions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Hotel or accommodation name'),
        'Updated stay',
      );
      await tester.tap(find.text('Save note'));
      await tester.pumpAndSettle();
      expect(find.text('Updated stay'), findsOneWidget);

      await tester.tap(find.byTooltip('Accommodation actions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Remove'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Updated stay'), findsNothing);
      final saved = (await fixture.repository.loadJourneys()).single;
      expect(saved.days.first.accommodation, isNull);
      expect(saved.days.first.entries.map((entry) => entry.title).toSet(), {
        'Second plan',
        'Third plan',
      });
    },
  );

  testWidgets(
    'failed accommodation removal shows feedback and keeps the note',
    (tester) async {
      final fixture = await _mountJourney(tester, _journey());
      await _openJourneyDetails(tester);
      fixture.store.failNextPrimaryWrite = true;

      await tester.tap(find.byTooltip('Accommodation actions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Remove'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Stay name'), findsOneWidget);
      expect(
        find.textContaining('Accommodation note could not be removed'),
        findsOneWidget,
      );
      expect(
        (await fixture.repository.loadJourneys())
            .single
            .days
            .first
            .accommodation
            ?.name,
        'Stay name',
      );
    },
  );
}

Future<void> _openJourneyDetails(WidgetTester tester) async {
  await tester.tap(find.text('My Trips').last);
  await tester.pumpAndSettle();
  await tester.tap(find.text('QA journey').last);
  await tester.pumpAndSettle();
}

Future<void> _openJourneyEditor(WidgetTester tester) async {
  await _openJourneyDetails(tester);
  await tester.tap(find.byTooltip('Edit journey'));
  await tester.pumpAndSettle();
}

Future<void> _chooseEndDate(WidgetTester tester, int date) async {
  await tester.tap(find.widgetWithText(OutlinedButton, 'End date'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('$date').last);
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

Future<
  ({
    SharedPreferencesPersonalJourneyRepository repository,
    _MemoryJourneyStore store,
  })
>
_mountJourney(WidgetTester tester, PersonalJourney journey) async {
  final store = _MemoryJourneyStore();
  final repository = SharedPreferencesPersonalJourneyRepository(store: store);
  await repository.saveJourney(journey);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        personalJourneyRepositoryProvider.overrideWithValue(repository),
        favouritesRepositoryProvider.overrideWithValue(
          SharedPreferencesFavouritesRepository(store: _MemoryFavouriteStore()),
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
  return (repository: repository, store: store);
}

PersonalJourney _journey({bool includeDayThree = false}) =>
    PersonalJourney.create(
      id: 'qa-journey',
      title: 'QA journey',
      startDate: DateTime.utc(DateTime.now().year + 1, 12, 10),
      endDate: DateTime.utc(DateTime.now().year + 1, 12, 12),
      days: [
        JourneyDay(
          dayNumber: 1,
          entries: const [
            JourneyEntry(
              id: 'first',
              type: JourneyEntryType.activity,
              title: 'First plan',
            ),
            JourneyEntry(
              id: 'second',
              type: JourneyEntryType.activity,
              title: 'Second plan',
            ),
            JourneyEntry(
              id: 'third',
              type: JourneyEntryType.activity,
              title: 'Third plan',
            ),
          ],
          accommodation: const JourneyAccommodation(
            name: 'Stay name',
            address: 'Stay address',
          ),
        ),
        JourneyDay(dayNumber: 2),
        JourneyDay(
          dayNumber: 3,
          entries: includeDayThree
              ? const [
                  JourneyEntry(
                    id: 'day-three-plan',
                    type: JourneyEntryType.activity,
                    title: 'Day three plan',
                  ),
                ]
              : const [],
        ),
      ],
      now: DateTime.utc(DateTime.now().year + 1, 12, 1),
    );

class _MemoryJourneyStore implements PersonalJourneyStore {
  final Map<String, String> values = {};
  bool failNextPrimaryWrite = false;

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    if (key == SharedPreferencesPersonalJourneyStore.storageKey &&
        failNextPrimaryWrite) {
      failNextPrimaryWrite = false;
      throw StateError('Simulated write failure');
    }
    values[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    values.remove(key);
  }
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
