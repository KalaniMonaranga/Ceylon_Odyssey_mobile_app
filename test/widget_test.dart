import 'package:ceylon_odyssey/app.dart';
import 'package:ceylon_odyssey/core/theme/theme_preference_repository.dart';
import 'package:ceylon_odyssey/core/theme/theme_preference_view_model.dart';
import 'package:ceylon_odyssey/features/favourites/data/favourites_repository.dart';
import 'package:ceylon_odyssey/features/favourites/viewmodels/favourites_view_model.dart';
import 'package:ceylon_odyssey/features/profile/data/traveller_profile_repository.dart';
import 'package:ceylon_odyssey/features/profile/viewmodels/traveller_profile_view_model.dart';
import 'package:ceylon_odyssey/features/my_trips/data/personal_journey_repository.dart';
import 'package:ceylon_odyssey/features/my_trips/viewmodels/my_trips_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Home and Explore discover destinations and open details', (
    tester,
  ) async {
    String? clipboardText;
    final binaryMessenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    binaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
      call,
    ) async {
      if (call.method == 'Clipboard.setData') {
        clipboardText =
            (call.arguments as Map<Object?, Object?>)['text'] as String;
        return null;
      }
      if (call.method == 'Clipboard.getData') {
        return {'text': clipboardText};
      }
      return null;
    });
    addTearDown(
      () => binaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final repository = SharedPreferencesFavouritesRepository(
      store: _MemoryFavouriteIdStore(),
    );
    final themeRepository = SharedPreferencesThemePreferenceRepository(
      store: _MemoryThemeModeStore(),
    );
    final profileRepository = SharedPreferencesTravellerProfileRepository(
      store: _MemoryTravellerProfileStore(),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          favouritesRepositoryProvider.overrideWithValue(repository),
          themePreferenceRepositoryProvider.overrideWithValue(themeRepository),
          travellerProfileRepositoryProvider.overrideWithValue(
            profileRepository,
          ),
          personalJourneyRepositoryProvider.overrideWithValue(
            SharedPreferencesPersonalJourneyRepository(
              store: _MemoryJourneyStore(),
            ),
          ),
        ],
        child: const CeylonOdysseyApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsWidgets);
    expect(find.text('Explore'), findsWidgets);
    expect(find.text('My Trips'), findsWidgets);
    expect(find.text('Favourites'), findsWidgets);
    expect(find.text('Profile'), findsWidgets);
    expect(find.text('Find your island story.'), findsOneWidget);
    expect(find.text('Explore Our Tour Packages'), findsOneWidget);
    expect(find.text('Journeys to inspire'), findsOneWidget);

    await tester.tap(find.text('See all packages'));
    await tester.pumpAndSettle();
    expect(find.text('Official tour packages'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Plan a trip'));
    await tester.tap(find.text('Plan a trip'));
    await tester.pumpAndSettle();
    expect(find.text('Tailor-made holiday enquiry'), findsOneWidget);
    await tester.ensureVisible(find.text('Create enquiry draft'));
    await tester.tap(find.text('Create enquiry draft'));
    await tester.pumpAndSettle();
    expect(
      find.text('Add a destination or an interest to create a useful draft.'),
      findsOneWidget,
    );
    await tester.enterText(
      find.byType(TextFormField).last,
      'Culture and wildlife',
    );
    await tester.ensureVisible(find.text('Create enquiry draft'));
    await tester.tap(find.text('Create enquiry draft'));
    await tester.pumpAndSettle();
    expect(find.text('Your enquiry draft'), findsOneWidget);
    expect(find.textContaining('nothing has been sent'), findsOneWidget);
    await tester.ensureVisible(find.text('Copy draft'));
    await tester.tap(find.text('Copy draft'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Draft copied. It has not been sent.'), findsOneWidget);
    expect(clipboardText, contains('Culture and wildlife'));
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Favourites').last);
    await tester.pumpAndSettle();
    expect(find.text('Your island list starts here'), findsOneWidget);
    await tester.tap(find.text('Explore destinations'));
    await tester.pumpAndSettle();
    expect(find.text('Find your next place'), findsOneWidget);
    await tester.tap(find.text('Home').last);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Miri');
    await tester.pumpAndSettle();
    expect(find.text('Mirissa'), findsWidgets);
    expect(find.text('Ella'), findsNothing);
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();

    final featuredExploreButton = find.text('Explore').first;
    await tester.ensureVisible(featuredExploreButton);
    await tester.tap(featuredExploreButton);
    await tester.pumpAndSettle();
    expect(find.text('Lion\'s Rock'), findsOneWidget);
    expect(
      find.text('Dambulla, Matale District, Central Province'),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Back to Explore'));
    await tester.pumpAndSettle();
    expect(find.text('Find your next place'), findsOneWidget);

    await tester.tap(
      find.ancestor(
        of: find.text('Beaches'),
        matching: find.byType(FilterChip),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Mirissa'), findsOneWidget);
    expect(find.text('Galle'), findsOneWidget);
    expect(find.text('Kandy'), findsNothing);

    await tester.enterText(find.byType(TextField), 'Kandy');
    await tester.pumpAndSettle();
    expect(find.text('No places found'), findsOneWidget);

    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(find.text('5 places'), findsOneWidget);

    final mirissaCard = find.text('Mirissa');
    await tester.scrollUntilVisible(
      mirissaCard,
      250,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(mirissaCard);
    await tester.pumpAndSettle();
    expect(find.text('Matara District, Southern Province'), findsOneWidget);
    expect(find.textContaining('November to April'), findsOneWidget);

    await tester.tap(find.byTooltip('Back to Explore'));
    await tester.pumpAndSettle();
    expect(find.text('Find your next place'), findsOneWidget);

    final savedMirissaCard = find.ancestor(
      of: find.text('Mirissa').last,
      matching: find.byType(Card),
    );
    final mirissaFavourite = find.descendant(
      of: savedMirissaCard,
      matching: find.byTooltip('Add to favourites'),
    );
    await tester.ensureVisible(mirissaFavourite);
    await tester.tap(mirissaFavourite);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Remove from favourites'), findsOneWidget);

    await tester.tap(find.text('Favourites').last);
    await tester.pumpAndSettle();
    expect(find.text('Mirissa'), findsOneWidget);
    expect(find.text('Matara District, Southern Province'), findsOneWidget);
    await tester.tap(find.text('Mirissa').last);
    await tester.pumpAndSettle();
    expect(find.text('Matara District, Southern Province'), findsOneWidget);
    expect(find.text('Favourited'), findsOneWidget);
    await tester.tap(find.byTooltip('Back to Explore'));
    await tester.pumpAndSettle();
    expect(find.text('Mirissa'), findsOneWidget);

    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    expect(find.text('Profile & settings'), findsOneWidget);
    expect(find.text('Appearance'), findsOneWidget);
    await tester.tap(find.text('My Trips').last);
    await tester.pumpAndSettle();
    expect(find.text('Start planning your own journey'), findsOneWidget);
    await tester.tap(find.text('Home').last);
    await tester.pumpAndSettle();
    expect(find.text('Find your island story.'), findsOneWidget);
  });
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

class _MemoryThemeModeStore implements ThemeModeStore {
  String? value;

  @override
  Future<String?> read(String key) async => value;

  @override
  Future<void> write(String key, String value) async {
    this.value = value;
  }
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

class _MemoryTravellerProfileStore implements TravellerProfileStore {
  String? value;

  @override
  Future<String?> read(String key) async => value;

  @override
  Future<void> write(String key, String value) async {
    this.value = value;
  }

  @override
  Future<void> remove(String key) async {
    value = null;
  }
}
