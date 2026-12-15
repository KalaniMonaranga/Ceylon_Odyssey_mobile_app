import 'dart:async';

import 'package:ceylon_odyssey/app.dart';
import 'package:ceylon_odyssey/core/routing/app_router.dart';
import 'package:ceylon_odyssey/core/models/geo_coordinates.dart';
import 'package:ceylon_odyssey/core/theme/theme_preference_repository.dart';
import 'package:ceylon_odyssey/core/theme/theme_preference_view_model.dart';
import 'package:ceylon_odyssey/features/favourites/data/favourites_repository.dart';
import 'package:ceylon_odyssey/features/favourites/viewmodels/favourites_view_model.dart';
import 'package:ceylon_odyssey/features/official_tours/data/tour_package_repository.dart';
import 'package:ceylon_odyssey/features/official_tours/models/tour_accommodation.dart';
import 'package:ceylon_odyssey/features/official_tours/models/tour_day.dart';
import 'package:ceylon_odyssey/features/official_tours/models/tour_filters.dart';
import 'package:ceylon_odyssey/features/official_tours/models/tour_package.dart';
import 'package:ceylon_odyssey/features/official_tours/models/tour_pricing.dart';
import 'package:ceylon_odyssey/features/official_tours/models/tour_stop.dart';
import 'package:ceylon_odyssey/features/official_tours/viewmodels/tour_package_providers.dart';
import 'package:ceylon_odyssey/features/official_tours/views/tour_catalog_screen.dart';
import 'package:ceylon_odyssey/features/official_tours/views/tour_package_details_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('empty catalogue is intentional and reachable from Home', (
    tester,
  ) async {
    await _mount(tester, _FixtureTourRepository(const []));
    expect(find.text('Find your island story.'), findsOneWidget);
    expect(find.text('Home'), findsWidgets);
    expect(find.text('My Trips'), findsWidgets);
    final toursShortcut = find.byTooltip('Browse official tour packages');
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
    final toursShortcut = find.byTooltip('Browse official tour packages');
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
      // This fake deliberately returns both statuses to verify the screen guard.
      await _mount(tester, _FixtureTourRepository([published, draft]));
      await _openCatalog(tester);

      expect(find.text('Published test itinerary'), findsOneWidget);
      expect(find.text('Unpublished test itinerary'), findsNothing);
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
      await tester.tap(find.text('Three day test tour'));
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
      await tester.tap(find.text('Seven day test tour'));
      await tester.pumpAndSettle();
      expect(find.text('7 days'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Day 7'),
        360,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Day 7'), findsOneWidget);
      expect(find.textContaining('USD '), findsNothing);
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
    await tester.tap(find.text('Light theme test tour'));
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
    await tester.tap(find.text('Dark theme test tour'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(TourPackageDetailsScreen)))
          .brightness,
      Brightness.dark,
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
  final toursShortcut = find.byTooltip('Browse official tour packages');
  await tester.ensureVisible(toursShortcut);
  await tester.tap(toursShortcut);
  await tester.pumpAndSettle();
}

// All package content below is synthetic test data; none is app catalogue data.
TourPackage _package({
  required String id,
  String? title,
  int duration = 3,
  TourPackageStatus status = TourPackageStatus.published,
  TourPricing? pricing = const TourPricing(samplePricePerTravellerCents: 25000),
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
    categoryIds: const ['test-category'],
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
