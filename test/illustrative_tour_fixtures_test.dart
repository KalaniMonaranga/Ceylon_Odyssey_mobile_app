import 'package:ceylon_odyssey/features/official_tours/data/illustrative_tour_fixtures.dart';
import 'package:ceylon_odyssey/features/official_tours/data/tour_package_repository.dart';
import 'package:ceylon_odyssey/features/official_tours/models/tour_accommodation.dart';
import 'package:ceylon_odyssey/features/official_tours/models/tour_package.dart';
import 'package:ceylon_odyssey/features/official_tours/models/tour_pricing.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'contains seven clearly labelled illustrative demonstration packages',
    () {
      final packages = IllustrativeTourFixtures.packages;
      expect(packages, hasLength(7));
      expect(
        packages.map((package) => package.title),
        containsAll([
          'Buddhist Heritage Pilgrimage',
          'Grand Sri Lanka Discovery',
          'Cultural Triangle Tour',
          'Hill Country Escape',
          'Wildlife and Adventure Tour',
          'Tropical Beach Holiday',
          'Complete Sri Lanka Experience',
        ]),
      );

      for (final package in packages) {
        expect(
          package.contentProvenance,
          TourContentProvenance.illustrativeDemo,
        );
        expect(package.contentLabel, contains('Illustrative demo'));
        expect(package.description, contains('Illustrative demonstration'));
        expect(package.status, TourPackageStatus.published);
        expect(package.archiveStatus, TourArchiveStatus.active);
        expect(package.days, isNotEmpty);
        expect(
          package.pricing!.provenance,
          TourPriceProvenance.illustrativeSample,
        );
        expect(
          package.durationDays,
          [10, 14, 7, 5, 8, 7, 20][packages.indexOf(package)],
        );
        expect(package.durationDays, package.days.length);
        expect(package.nights, package.durationDays - 1);
        for (var index = 0; index < package.days.length; index++) {
          final day = package.days[index];
          expect(day.dayNumber, index + 1);
          expect(day.stops.length, greaterThanOrEqualTo(2));
          expect(
            day.stops.map((stop) => stop.sequence),
            List.generate(day.stops.length, (stopIndex) => stopIndex + 1),
          );
          for (final stop in day.stops) {
            expect(stop.title, isNotEmpty);
            expect(day.description, isNotEmpty);
            expect(stop.externalMapUrl, startsWith('https://'));
          }
          if (index < package.nights) {
            final lodging = day.overnightAccommodation!;
            expect(lodging.name, isNotEmpty);
            expect(lodging.address, contains('Sri Lanka'));
            expect(
              lodging.confirmation,
              TourAccommodationConfirmation.unconfirmed,
            );
          }
        }
        expect(TourPackage.fromJson(package.toJson()).title, package.title);
      }
    },
  );

  test(
    'fixtures are supplied through the existing repository abstraction',
    () async {
      final repository = LocalTourPackageRepository(
        packages: IllustrativeTourFixtures.packages,
      );
      expect(await repository.listPublishedPackages(), hasLength(7));
    },
  );

  test(
    'illustrative demo content cannot contain company-confirmed pricing',
    () {
      final original = IllustrativeTourFixtures.packages.first;
      final invalid = TourPackage(
        id: original.id,
        title: original.title,
        summary: original.summary,
        description: original.description,
        days: original.days,
        nights: original.nights,
        categoryIds: original.categoryIds,
        pricing: const TourPricing(
          samplePricePerTravellerCents: 100000,
          provenance: TourPriceProvenance.companyApproved,
        ),
        version: original.version,
        status: original.status,
        contentProvenance: original.contentProvenance,
        archiveStatus: original.archiveStatus,
        createdAt: original.createdAt,
        updatedAt: original.updatedAt,
        publishedAt: original.publishedAt,
      );
      expect(() => invalid.validate(), throwsException);
    },
  );
}
