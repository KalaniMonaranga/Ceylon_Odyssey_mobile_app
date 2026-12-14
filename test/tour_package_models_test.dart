import 'package:ceylon_odyssey/core/models/geo_coordinates.dart';
import 'package:ceylon_odyssey/features/official_tours/models/tour_accommodation.dart';
import 'package:ceylon_odyssey/features/official_tours/models/tour_day.dart';
import 'package:ceylon_odyssey/features/official_tours/models/tour_departure.dart';
import 'package:ceylon_odyssey/features/official_tours/models/tour_filters.dart';
import 'package:ceylon_odyssey/features/official_tours/models/tour_model_helpers.dart';
import 'package:ceylon_odyssey/features/official_tours/models/tour_package.dart';
import 'package:ceylon_odyssey/features/official_tours/models/tour_pricing.dart';
import 'package:ceylon_odyssey/features/official_tours/models/tour_stop.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'serializes an arbitrary-length package with ordered stops and lodging',
    () {
      final package = _package(
        id: 'tour-stable-id',
        durationDays: 21,
        stops: const [
          TourStop(
            id: 'stop-sigiriya',
            sequence: 1,
            type: TourStopType.destinationVisit,
            title: 'Sigiriya',
            destinationId: 'sigiriya',
            coordinates: GeoCoordinates(latitude: 7.957, longitude: 80.76),
          ),
          TourStop(
            id: 'stop-guided-walk',
            sequence: 2,
            type: TourStopType.activity,
            title: 'Guided walk',
            time: '09:30',
          ),
        ],
        accommodation: const TourAccommodation(
          name: 'Sample hotel record',
          address: 'Address from company content',
          coordinates: GeoCoordinates(latitude: 7.95, longitude: 80.75),
        ),
        departures: [
          TourDeparture(
            id: 'departure-1',
            departureDate: DateTime.utc(2030, 1, 1),
            returnDate: DateTime.utc(2030, 1, 21),
            acceptingApplications: true,
          ),
        ],
      );

      final restored = TourPackage.fromJson(package.toJson());
      expect(restored.id, 'tour-stable-id');
      expect(restored.version, package.version);
      expect(restored.durationDays, 21);
      expect(restored.nights, 20);
      expect(restored.days.first.stops.map((stop) => stop.id), [
        'stop-sigiriya',
        'stop-guided-walk',
      ]);
      expect(
        restored.days.first.overnightAccommodation?.name,
        'Sample hotel record',
      );
      expect(restored.destinationIds, ['sigiriya']);
      expect(restored.pricing?.samplePricePerTravellerCents, 123456);
      expect(restored.departures.single.acceptingApplications, isTrue);
      expect(restored.createdAt.isUtc, isTrue);
      expect(restored.publishedAt?.isUtc, isTrue);
    },
  );

  test(
    'accepts variable itinerary lengths without fixed duration templates',
    () {
      for (final duration in [1, 3, 7, 14, 20, 30]) {
        final package = _package(id: 'tour-$duration', durationDays: duration);
        expect(package.durationDays, duration);
        expect(
          TourPackage.fromJson(package.toJson()).days,
          hasLength(duration),
        );
      }
    },
  );

  test('keeps accommodation optional and independent from day stops', () {
    final day = TourDay(
      dayNumber: 1,
      stops: const [
        TourStop(
          id: 'visit-1',
          sequence: 1,
          type: TourStopType.destinationVisit,
          title: 'A visit',
        ),
      ],
    );
    expect(day.overnightAccommodation, isNull);
    final restored = TourDay.fromJson(day.toJson());
    expect(restored.stops, hasLength(1));
    expect(restored.overnightAccommodation, isNull);
  });

  test(
    'USD sample price uses integer cents and computes traveller estimates',
    () {
      const pricing = TourPricing(samplePricePerTravellerCents: 12345);
      expect(pricing.toJson()['currencyCode'], 'USD');
      expect(pricing.estimatedTotalCents(3), 37035);
      expect(
        () => pricing.estimatedTotalCents(0),
        throwsA(isA<TourValidationException>()),
      );
      expect(
        () => TourPricing(samplePricePerTravellerCents: 0).validate(),
        throwsA(isA<TourValidationException>()),
      );
      expect(
        () => TourPricing.fromJson({
          'samplePricePerTravellerCents': 100,
          'currencyCode': 'LKR',
        }),
        throwsFormatException,
      );
    },
  );

  test('validates day counts, stop order, dates, timestamps and versions', () {
    final valid = _package(durationDays: 3);
    final invalidDayNumbers = TourPackage(
      id: valid.id,
      title: valid.title,
      nights: valid.nights,
      days: [TourDay(dayNumber: 2), ...valid.days.skip(1)],
      categoryIds: valid.categoryIds,
      version: valid.version,
      status: valid.status,
      pricing: valid.pricing,
      createdAt: valid.createdAt,
      updatedAt: valid.updatedAt,
      publishedAt: valid.publishedAt,
    );
    expect(invalidDayNumbers.durationDays, 3);
    expect(
      () => invalidDayNumbers.validate(),
      throwsA(isA<TourValidationException>()),
    );

    expect(
      () => TourDay(
        dayNumber: 1,
        stops: const [
          TourStop(
            id: 'later',
            sequence: 2,
            type: TourStopType.activity,
            title: 'Out of order',
          ),
        ],
      ).validate(),
      throwsA(isA<TourValidationException>()),
    );
    expect(
      () => TourDeparture(
        id: 'bad-range',
        departureDate: DateTime.utc(2030, 2, 2),
        returnDate: DateTime.utc(2030, 2, 1),
      ).validate(),
      throwsA(isA<TourValidationException>()),
    );
    expect(
      () => TourPackage.fromJson({...valid.toJson(), 'version': 0}),
      throwsA(isA<TourValidationException>()),
    );
  });

  test('rejects unsupported schema and malformed coordinate/date values', () {
    final valid = _package(durationDays: 3).toJson();
    expect(
      () => TourPackage.fromJson({...valid, 'schemaVersion': 2}),
      throwsFormatException,
    );
    expect(
      () => GeoCoordinates.fromJson({'latitude': 100, 'longitude': 0}),
      throwsFormatException,
    );
    expect(
      () => TourDeparture.fromJson({
        'id': 'departure',
        'departureDate': '2030-02-29',
        'returnDate': '2030-03-01',
        'acceptingApplications': false,
      }),
      throwsFormatException,
    );
  });

  test('validates duration and budget filter ranges', () {
    expect(
      () => TourFilters(minimumDurationDays: 8, maximumDurationDays: 7),
      throwsA(isA<TourValidationException>()),
    );
    expect(
      () => TourFilters(minimumBudgetCents: 500, maximumBudgetCents: 400),
      throwsA(isA<TourValidationException>()),
    );
  });
}

TourPackage _package({
  String id = 'sample-test-package',
  int durationDays = 3,
  List<TourStop> stops = const [],
  TourAccommodation? accommodation,
  List<TourDeparture> departures = const [],
}) {
  final now = DateTime.utc(2029, 1, 1);
  return TourPackage(
    id: id,
    title: 'Test package data',
    summary: 'Test-only model fixture',
    description: 'Not a real company package.',
    days: [
      for (var index = 0; index < durationDays; index++)
        TourDay(
          dayNumber: index + 1,
          stops: index == 0 ? stops : const [],
          overnightAccommodation: index == 0 ? accommodation : null,
        ),
    ],
    nights: durationDays - 1,
    categoryIds: const ['culture'],
    pricing: const TourPricing(samplePricePerTravellerCents: 123456),
    departures: departures,
    version: 2,
    status: TourPackageStatus.published,
    createdAt: now,
    updatedAt: now,
    publishedAt: now,
  );
}
