import 'package:shared_preferences/shared_preferences.dart';

import 'dart:async';

import 'package:ceylon_odyssey/app.dart';
import 'package:ceylon_odyssey/core/routing/app_router.dart';
import 'package:ceylon_odyssey/core/models/geo_coordinates.dart';
import 'package:ceylon_odyssey/core/theme/theme_preference_repository.dart';
import 'package:ceylon_odyssey/core/theme/theme_preference_view_model.dart';
import 'package:ceylon_odyssey/features/favourites/data/favourites_repository.dart';
import 'package:ceylon_odyssey/features/favourites/viewmodels/favourites_view_model.dart';
import 'package:ceylon_odyssey/features/official_tours/data/tour_package_repository.dart';
import 'package:ceylon_odyssey/features/official_tours/data/illustrative_tour_fixtures.dart';
import 'package:ceylon_odyssey/features/official_tours/models/tour_accommodation.dart';
import 'package:ceylon_odyssey/features/official_tours/models/tour_day.dart';
import 'package:ceylon_odyssey/features/official_tours/models/tour_estimator.dart';
import 'package:ceylon_odyssey/features/official_tours/models/tour_filters.dart';
import 'package:ceylon_odyssey/features/official_tours/models/tour_model_helpers.dart';
import 'package:ceylon_odyssey/features/official_tours/models/tour_catalog_search.dart';
import 'package:ceylon_odyssey/features/official_tours/models/tour_package.dart';
import 'package:ceylon_odyssey/features/official_tours/models/tour_pricing.dart';
import 'package:ceylon_odyssey/features/official_tours/models/tour_stop.dart';
import 'package:ceylon_odyssey/features/official_tours/viewmodels/tour_package_providers.dart';
import 'package:ceylon_odyssey/features/official_tours/views/tour_catalog_screen.dart';
import 'package:ceylon_odyssey/features/official_tours/views/tour_package_details_screen.dart';
import 'package:ceylon_odyssey/features/official_tours/widgets/tour_package_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'guest can open Tours directly, save a package and reopen from Saved',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final item = IllustrativeTourFixtures.packages.first;
      await _mount(tester, _FixtureTourRepository([item]));
      await tester.tap(find.text('Tours'));
      await tester.pumpAndSettle();
      await _tapVisible(tester, find.byTooltip('Save tour'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Remove saved tour'), findsOneWidget);
      await tester.tap(find.text('Saved'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(Tab, 'Tours'));
      await tester.pumpAndSettle();
      expect(find.text(item.title), findsOneWidget);
      await _tapVisible(tester, find.text('View itinerary'));
      await tester.pumpAndSettle();
      expect(find.byType(TourPackageDetailsScreen), findsOneWidget);
    },
  );
  testWidgets(
    'illustrative package provenance is visible in cards and details',
    (tester) async {
      final package = IllustrativeTourFixtures.packages.first;
      await _mount(tester, _FixtureTourRepository([package]));
      await _openCatalog(tester);
      expect(find.text(package.contentLabel!), findsOneWidget);
      await _tapVisible(tester, find.text(package.title));
      await tester.pumpAndSettle();
      expect(find.text(package.contentLabel!), findsOneWidget);
    },
  );

  testWidgets('empty catalogue is intentional and reachable from Home', (
    tester,
  ) async {
    await _mount(tester, _FixtureTourRepository(const []));
    expect(find.text('Ceylon Odyssey'), findsOneWidget);
    expect(find.text('Home'), findsWidgets);
    expect(find.text('My Trips'), findsWidgets);
    final toursShortcut = find.text('See all packages');
    await tester.ensureVisible(toursShortcut);
    await tester.tap(toursShortcut);
    await tester.pumpAndSettle();

    expect(find.byType(TourCatalogScreen), findsOneWidget);
    expect(find.text('Official tours are being prepared'), findsOneWidget);
    expect(find.text('Explore destinations'), findsOneWidget);
    expect(find.text('My Trips'), findsWidgets);
  });

  testWidgets('catalogue loading and error states are shown', (tester) async {
    final completer = Completer<List<TourPackage>>();
    await _mount(tester, _FixtureTourRepository.fromFuture(completer.future));
    final toursShortcut = find.text('See all packages');
    await tester.ensureVisible(toursShortcut);
    await tester.tap(toursShortcut);
    await tester.pump();
    await tester.pump();
    expect(find.text('Loading published tour packages...'), findsOneWidget);

    completer.completeError(StateError('test repository error'));
    await tester.pumpAndSettle();
    expect(find.text('Tour packages could not be loaded'), findsOneWidget);
    expect(
      find.text('Please try again. Your saved journeys are unaffected.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'catalogue displays published packages and hides unpublished packages',
    (tester) async {
      final published = _package(
        id: 'published-package',
        title: 'Published test itinerary',
        duration: 3,
        pricing: const TourPricing(samplePricePerTravellerCents: 12345),
      );
      final draft = _package(
        id: 'unpublished-package',
        title: 'Unpublished test itinerary',
        status: TourPackageStatus.unpublished,
        pricing: null,
      );
      final archived = _package(
        id: 'archived-package',
        title: 'Archived test itinerary',
        archiveStatus: TourArchiveStatus.archived,
      );
      // This fake deliberately returns both statuses to verify the screen guard.
      await _mount(
        tester,
        _FixtureTourRepository([published, draft, archived]),
      );
      await _openCatalog(tester);

      expect(find.text('Published test itinerary'), findsOneWidget);
      expect(find.text('Unpublished test itinerary'), findsNothing);
      expect(find.text('Archived test itinerary'), findsNothing);
      expect(find.textContaining('3 days'), findsOneWidget);
      expect(find.textContaining('USD 123.45'), findsOneWidget);
    },
  );

  testWidgets(
    'details render variable itinerary lengths, stops and optional data',
    (tester) async {
      final threeDayTour = _package(
        id: 'three-day-test',
        title: 'Three day test tour',
        duration: 3,
        pricing: const TourPricing(samplePricePerTravellerCents: 12345),
        firstDayStops: const [
          TourStop(
            id: 'galle-stop',
            sequence: 1,
            type: TourStopType.destinationVisit,
            title: 'Fort visit',
            destinationId: 'galle',
            coordinates: GeoCoordinates(latitude: 6.026, longitude: 80.217),
            description: 'Test-only stop fixture.',
          ),
          TourStop(
            id: 'walk-stop',
            sequence: 2,
            type: TourStopType.activity,
            title: 'Evening walk',
            time: '17:30',
          ),
        ],
        accommodation: const TourAccommodation(
          name: 'Test-only lodging fixture',
          address: 'Test address fixture',
          coordinates: GeoCoordinates(latitude: 6.02, longitude: 80.21),
        ),
      );
      final sevenDayTour = _package(
        id: 'seven-day-test',
        title: 'Seven day test tour',
        duration: 7,
        pricing: null,
      );
      await _mount(
        tester,
        _FixtureTourRepository([threeDayTour, sevenDayTour]),
      );
      await _openCatalog(tester);
      await _tapVisible(tester, find.text('Three day test tour'));
      await tester.pumpAndSettle();

      expect(find.byType(TourPackageDetailsScreen), findsOneWidget);
      expect(find.text('3 days'), findsOneWidget);
      expect(find.text('2 nights'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Galle'),
        240,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Galle'), findsOneWidget);
      expect(find.text('Destination visit'), findsOneWidget);
      expect(find.text('Activity'), findsOneWidget);
      expect(find.text('Evening walk'), findsOneWidget);
      expect(find.text('USD 123.45'), findsOneWidget);
      expect(find.text('Test-only lodging fixture'), findsOneWidget);
      expect(find.text('Test address fixture'), findsOneWidget);
      expect(find.textContaining('6.026, 80.217'), findsOneWidget);
      expect(
        find.textContaining('Not a confirmed reservation'),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.text('Day 3'),
        260,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Day 3'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await _tapVisible(tester, find.text('Seven day test tour'));
      await tester.pumpAndSettle();
      expect(find.text('7 days'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Day 7'),
        360,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Day 7'), findsOneWidget);
      expect(find.textContaining(RegExp(r'USD \d')), findsNothing);
      expect(find.textContaining('Coordinates'), findsNothing);
      expect(find.text('Planned overnight accommodation'), findsNothing);
    },
  );

  testWidgets('catalogue and details respect the light theme', (tester) async {
    await _mount(
      tester,
      _FixtureTourRepository([
        _package(id: 'light-theme-tour', title: 'Light theme test tour'),
      ]),
      themeMode: ThemeMode.light,
    );
    await _openCatalog(tester);
    expect(
      Theme.of(tester.element(find.byType(TourCatalogScreen))).brightness,
      Brightness.light,
    );
    await _tapVisible(tester, find.text('Light theme test tour'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(TourPackageDetailsScreen)))
          .brightness,
      Brightness.light,
    );
  });

  testWidgets('catalogue and details respect the dark theme', (tester) async {
    await _mount(
      tester,
      _FixtureTourRepository([
        _package(id: 'dark-theme-tour', title: 'Dark theme test tour'),
      ]),
      themeMode: ThemeMode.dark,
    );
    await _openCatalog(tester);
    expect(
      Theme.of(tester.element(find.byType(TourCatalogScreen))).brightness,
      Brightness.dark,
    );
    await _tapVisible(tester, find.text('Dark theme test tour'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(TourPackageDetailsScreen)))
          .brightness,
      Brightness.dark,
    );
  });

  testWidgets('search is case-insensitive, clearable and shows no results', (
    tester,
  ) async {
    final package = _package(
      id: 'search-fixture',
      title: 'Southern Coast Sample',
      firstDayStops: const [
        TourStop(
          id: 'search-galle-stop',
          sequence: 1,
          type: TourStopType.destinationVisit,
          title: 'Fort visit',
          destinationId: 'galle',
        ),
      ],
    );
    await _mount(tester, _FixtureTourRepository([package]));
    await _openCatalog(tester);

    final searchField = find.byKey(const Key('tour-search-field'));
    await tester.enterText(searchField, 'gALLe');
    await tester.pumpAndSettle();
    expect(find.text('Southern Coast Sample'), findsOneWidget);

    await tester.enterText(searchField, 'no matching package');
    await tester.pumpAndSettle();
    expect(find.text('No tours match your search'), findsOneWidget);
    await _tapVisible(tester, find.text('Reset search and filters'));
    await tester.pumpAndSettle();
    expect(find.text('Southern Coast Sample'), findsOneWidget);

    await tester.enterText(searchField, 'coast');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tour-search-clear')));
    await tester.pumpAndSettle();
    expect(find.text('Southern Coast Sample'), findsOneWidget);
  });

  testWidgets('duration, budget, category and destination combine and reset', (
    tester,
  ) async {
    final matches = _package(
      id: 'combined-match',
      title: 'Combined filter match',
      duration: 3,
      pricing: const TourPricing(samplePricePerTravellerCents: 10000),
      categoryIds: const ['coast'],
      firstDayStops: const [
        TourStop(
          id: 'combined-galle',
          sequence: 1,
          type: TourStopType.destinationVisit,
          title: 'Galle visit',
          destinationId: 'galle',
        ),
      ],
    );
    final expensive = _package(
      id: 'combined-expensive',
      title: 'Over budget test',
      duration: 3,
      pricing: const TourPricing(samplePricePerTravellerCents: 50000),
      categoryIds: const ['coast'],
      firstDayStops: matches.days.first.stops,
    );
    final longTour = _package(
      id: 'combined-long',
      title: 'Long duration test',
      duration: 7,
      pricing: const TourPricing(samplePricePerTravellerCents: 10000),
      categoryIds: const ['coast'],
      firstDayStops: matches.days.first.stops,
    );
    final otherDestination = _package(
      id: 'combined-destination',
      title: 'Other destination test',
      duration: 3,
      pricing: const TourPricing(samplePricePerTravellerCents: 10000),
      categoryIds: const ['coast'],
      firstDayStops: const [
        TourStop(
          id: 'combined-ella',
          sequence: 1,
          type: TourStopType.destinationVisit,
          title: 'Ella visit',
          destinationId: 'ella',
        ),
      ],
    );
    await _mount(
      tester,
      _FixtureTourRepository([matches, expensive, longTour, otherDestination]),
    );
    await _openCatalog(tester);

    await tester.tap(find.byKey(const Key('tour-duration-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('3 days').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tour-budget-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Up to USD 100.00').last);
    await tester.pumpAndSettle();
    await _tapVisible(tester, find.byKey(const Key('tour-facet-filters')));
    await _tapVisible(tester, find.widgetWithText(FilterChip, 'coast'));
    await tester.pumpAndSettle();
    await _tapVisible(tester, find.widgetWithText(FilterChip, 'Galle'));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<FilterChip>(find.widgetWithText(FilterChip, 'coast'))
          .selected,
      isTrue,
    );
    expect(
      tester
          .widget<FilterChip>(find.widgetWithText(FilterChip, 'Galle'))
          .selected,
      isTrue,
    );
    expect(
      tester
          .widget<DropdownButton<int?>>(
            find.descendant(
              of: find.byKey(const Key('tour-duration-filter')),
              matching: find.byType(DropdownButton<int?>),
            ),
          )
          .value,
      3,
    );
    expect(
      tester
          .widget<DropdownButton<int?>>(
            find.descendant(
              of: find.byKey(const Key('tour-budget-filter')),
              matching: find.byType(DropdownButton<int?>),
            ),
          )
          .value,
      10000,
    );
    await _scrollIntoView(tester, find.text('Combined filter match'));
    expect(find.text('Combined filter match'), findsOneWidget);
    expect(find.text('Over budget test'), findsNothing);
    expect(find.text('Long duration test'), findsNothing);
    expect(find.text('Other destination test'), findsNothing);

    await _tapVisible(tester, find.byKey(const Key('tour-filters-reset')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<FilterChip>(find.widgetWithText(FilterChip, 'coast'))
          .selected,
      isFalse,
    );
    expect(
      tester
          .widget<FilterChip>(find.widgetWithText(FilterChip, 'Galle'))
          .selected,
      isFalse,
    );
    await _scrollIntoView(tester, find.text('Combined filter match'));
    expect(find.text('Combined filter match'), findsOneWidget);
    await _scrollIntoView(tester, find.text('Over budget test'));
    expect(find.text('Over budget test'), findsOneWidget);
    await _scrollIntoView(tester, find.text('Long duration test'));
    expect(find.text('Long duration test'), findsOneWidget);
    await _scrollIntoView(tester, find.text('Other destination test'));
    expect(find.text('Other destination test'), findsOneWidget);
  });

  testWidgets('estimator handles traveller changes and missing prices', (
    tester,
  ) async {
    final priced = _package(
      id: 'estimate-priced',
      title: 'Estimate test tour',
      pricing: const TourPricing(samplePricePerTravellerCents: 10001),
    );
    final unpriced = _package(
      id: 'estimate-unpriced',
      title: 'Price request test tour',
      pricing: null,
    );
    await _mount(tester, _FixtureTourRepository([priced, unpriced]));
    await _openCatalog(tester);
    await _tapVisible(tester, find.text('Estimate test tour'));
    await tester.pumpAndSettle();
    expect(find.byType(TourPackageDetailsScreen), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('tour-estimated-total')),
      240,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.byKey(const Key('tour-estimated-total')), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('tour-estimated-total'))).data,
      'USD 100.01',
    );
    await tester.scrollUntilVisible(
      find.byKey(const Key('tour-traveller-count')),
      160,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byKey(const Key('tour-traveller-count')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('3 travellers').last);
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const Key('tour-estimated-total'))).data,
      'USD 300.03',
    );
    expect(find.textContaining('not a confirmed quotation'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await _tapVisible(tester, find.text('Price request test tour'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('tour-price-on-request')),
      240,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Price on request'), findsOneWidget);
    expect(find.byKey(const Key('tour-estimated-total')), findsNothing);
  });

  testWidgets('preferred date shows the expected end date', (tester) async {
    await _mount(
      tester,
      _FixtureTourRepository([
        _package(id: 'date-fixture', title: 'Date test tour', duration: 3),
      ]),
    );
    await _openCatalog(tester);
    await _tapVisible(tester, find.text('Date test tour'));
    await tester.pumpAndSettle();
    await _scrollDetailsIntoView(
      tester,
      find.byKey(const Key('tour-preferred-date')),
    );
    await tester.tap(find.byKey(const Key('tour-preferred-date')));
    await tester.pumpAndSettle();
    await tester.tap(
      find
          .descendant(
            of: find.byType(CalendarDatePicker),
            matching: find.textContaining('${DateTime.now().year}'),
          )
          .first,
    );
    await tester.pumpAndSettle();
    final year = DateTime.now().year + 5;
    await tester.scrollUntilVisible(
      find.text('$year'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('$year'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('12').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const Key('tour-expected-end-date'))).data,
      contains('$year'),
    );
    expect(find.textContaining('not confirmed'), findsOneWidget);
  });

  mainModelTests();
}

Future<void> _scrollDetailsIntoView(WidgetTester tester, Finder finder) async {
  final listView = find.byType(ListView).last;
  for (var attempt = 0; attempt < 12; attempt++) {
    if (finder.evaluate().isEmpty) {
      await tester.drag(listView, const Offset(0, -220));
      await tester.pumpAndSettle();
      continue;
    }
    final center = tester.getCenter(finder);
    if (center.dy >= 104 && center.dy <= 512) return;
    await tester.drag(listView, Offset(0, center.dy > 512 ? -220 : 220));
    await tester.pumpAndSettle();
  }
}

void mainModelTests() {
  test(
    'search helper matches package text and destination case-insensitively',
    () {
      final package = _package(
        id: 'search-unit',
        title: 'Island Sample',
        firstDayStops: const [
          TourStop(
            id: 'destination-unit',
            sequence: 1,
            type: TourStopType.destinationVisit,
            title: 'Southern Fort',
            destinationId: 'galle',
          ),
        ],
      );
      expect(tourMatchesSearch(package, 'iSlAnD'), isTrue);
      expect(tourMatchesSearch(package, 'SYNTHETIC'), isTrue);
      expect(
        tourMatchesSearch(
          package,
          'GALLe',
          destinationNames: {'galle': 'Galle'},
        ),
        isTrue,
      );
      expect(tourMatchesSearch(package, 'absent'), isFalse);
    },
  );

  test('estimates use integer USD cents and validate traveller count', () {
    expect(
      estimateTourTotalCents(pricePerTravellerCents: 10001, travellerCount: 3),
      30003,
    );
    expect(
      formatUsdCents(
        estimateTourTotalCents(
          pricePerTravellerCents: 10001,
          travellerCount: 3,
        ),
      ),
      'USD 300.03',
    );
    expect(
      () => estimateTourTotalCents(
        pricePerTravellerCents: 10000,
        travellerCount: 0,
      ),
      throwsA(isA<TourValidationException>()),
    );
    expect(
      () => estimateTourTotalCents(
        pricePerTravellerCents: 0x7fffffffffffffff,
        travellerCount: 2,
      ),
      throwsA(isA<TourValidationException>()),
    );
    expect(
      estimateTourTotalCents(
        pricePerTravellerCents: 9007199254740991,
        travellerCount: 1,
      ),
      9007199254740991,
    );
    expect(
      () => estimateTourTotalCents(
        pricePerTravellerCents: 9007199254740991,
        travellerCount: 2,
      ),
      throwsA(isA<TourValidationException>()),
    );
  });

  test('preferred date calculations respect duration and validate dates', () {
    final start = DateTime(2028, 2, 28);
    expect(expectedTourEndDate(start, 1), DateTime(2028, 2, 28));
    expect(expectedTourEndDate(start, 3), DateTime(2028, 3, 1));
    expect(
      isValidPreferredStartDate(
        DateTime(2030, 1, 3),
        today: DateTime(2030, 1, 2),
      ),
      isTrue,
    );
    expect(
      isValidPreferredStartDate(
        DateTime(2030, 1, 1),
        today: DateTime(2030, 1, 2),
      ),
      isFalse,
    );
    expect(isValidPreferredStartDate(null), isFalse);
    expect(
      () => expectedTourEndDate(start, 0),
      throwsA(isA<TourValidationException>()),
    );
  });
}

Future<void> _mount(
  WidgetTester tester,
  TourPackageRepository repository, {
  ThemeMode themeMode = ThemeMode.light,
}) async {
  appRouter.go('/');
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        tourPackageRepositoryProvider.overrideWithValue(repository),
        favouritesRepositoryProvider.overrideWithValue(
          SharedPreferencesFavouritesRepository(store: _MemoryFavouriteStore()),
        ),
        themePreferenceRepositoryProvider.overrideWithValue(
          SharedPreferencesThemePreferenceRepository(
            store: _MemoryThemeStore(themeMode.name),
          ),
        ),
      ],
      child: const CeylonOdysseyApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _openCatalog(WidgetTester tester) async {
  final toursShortcut = find.text('See all packages');
  await tester.ensureVisible(toursShortcut);
  await tester.tap(toursShortcut);
  await tester.pumpAndSettle();
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await _scrollIntoView(tester, finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _scrollIntoView(WidgetTester tester, Finder finder) async {
  final scrollView = find.byType(CustomScrollView).last;
  final screenHeight =
      tester.view.physicalSize.height / tester.view.devicePixelRatio;
  for (var attempt = 0; attempt < 12; attempt++) {
    if (finder.evaluate().isEmpty) {
      await tester.drag(scrollView, const Offset(0, -240));
      await tester.pumpAndSettle();
      continue;
    }
    final center = tester.getCenter(finder);
    if (center.dy >= 104 && center.dy <= screenHeight - 88) break;
    await tester.drag(
      scrollView,
      Offset(0, center.dy > screenHeight - 88 ? -240 : 240),
    );
    await tester.pumpAndSettle();
  }
}

// All package content below is synthetic test data; none is app catalogue data.
TourPackage _package({
  required String id,
  String? title,
  int duration = 3,
  TourPackageStatus status = TourPackageStatus.published,
  TourArchiveStatus archiveStatus = TourArchiveStatus.active,
  TourPricing? pricing = const TourPricing(samplePricePerTravellerCents: 25000),
  List<String> categoryIds = const ['test-category'],
  List<TourStop> firstDayStops = const [],
  TourAccommodation? accommodation,
}) {
  final timestamp = DateTime.utc(2030, 1, 1);
  return TourPackage(
    id: id,
    title: title ?? 'Test package $id',
    summary: 'Synthetic test summary.',
    description: 'Synthetic test description.',
    nights: duration - 1,
    categoryIds: categoryIds,
    days: [
      for (var day = 1; day <= duration; day++)
        TourDay(
          dayNumber: day,
          title: day == 1 ? 'Arrival day' : '',
          stops: day == 1 ? firstDayStops : const [],
          overnightAccommodation: day == 1 ? accommodation : null,
        ),
    ],
    pricing: pricing,
    version: 1,
    status: status,
    archiveStatus: archiveStatus,
    createdAt: timestamp,
    updatedAt: timestamp,
    publishedAt: status == TourPackageStatus.published ? timestamp : null,
  );
}

class _FixtureTourRepository implements TourPackageRepository {
  _FixtureTourRepository(this.packages) : _future = null {
    for (final package in packages) {
      package.validate();
    }
  }

  _FixtureTourRepository.fromFuture(Future<List<TourPackage>> future)
    : packages = const [],
      _future = future;

  final List<TourPackage> packages;
  final Future<List<TourPackage>>? _future;

  @override
  Future<TourPackage?> getPublishedPackage(String packageId) async =>
      packages.where((package) => package.id == packageId).firstOrNull;

  @override
  Future<List<TourPackage>> listPublishedPackages({TourFilters? filters}) =>
      _future ?? Future.value(packages);
}

class _MemoryFavouriteStore implements FavouriteIdStore {
  @override
  Future<List<String>?> readStringList(String key) async => null;

  @override
  Future<void> writeStringList(String key, List<String> values) async {}
}

class _MemoryThemeStore implements ThemeModeStore {
  _MemoryThemeStore(this.value);

  final String? value;

  @override
  Future<String?> read(String key) async => value;

  @override
  Future<void> write(String key, String value) async {}
}
