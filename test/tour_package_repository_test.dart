import 'package:ceylon_odyssey/features/official_tours/data/tour_package_repository.dart';
import 'package:ceylon_odyssey/features/official_tours/models/tour_day.dart';
import 'package:ceylon_odyssey/features/official_tours/models/tour_filters.dart';
import 'package:ceylon_odyssey/features/official_tours/models/tour_model_helpers.dart';
import 'package:ceylon_odyssey/features/official_tours/models/tour_package.dart';
import 'package:ceylon_odyssey/features/official_tours/models/tour_pricing.dart';
import 'package:ceylon_odyssey/features/official_tours/models/tour_stop.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'local repository starts empty and does not invent package content',
    () async {
      final repository = LocalTourPackageRepository();
      expect(await repository.listPublishedPackages(), isEmpty);
      expect(await repository.getPublishedPackage('unknown'), isNull);
    },
  );

  test('lists only published packages matching combined filters', () async {
    final repository = LocalTourPackageRepository(
      packages: [
        _package(
          id: 'fit',
          days: 7,
          priceCents: 45000,
          categories: const ['culture', 'rail'],
          destinationId: 'ella',
        ),
        _package(
          id: 'wrong-duration',
          days: 12,
          priceCents: 30000,
          categories: const ['culture'],
          destinationId: 'ella',
        ),
        _package(
          id: 'wrong-destination',
          days: 7,
          priceCents: 30000,
          categories: const ['culture'],
          destinationId: 'galle',
        ),
        _package(
          id: 'draft',
          days: 7,
          priceCents: 30000,
          categories: const ['culture'],
          destinationId: 'ella',
          status: TourPackageStatus.draft,
        ),
      ],
    );

    final result = await repository.listPublishedPackages(
      filters: TourFilters(
        minimumDurationDays: 5,
        maximumDurationDays: 10,
        minimumBudgetCents: 40000,
        maximumBudgetCents: 50000,
        categoryIds: const ['culture'],
        destinationIds: const ['ella'],
      ),
    );
    expect(result.map((package) => package.id), ['fit']);
  });

  test('published package lookup hides drafts and missing IDs', () async {
    final published = _package(id: 'published');
    final draft = _package(id: 'draft', status: TourPackageStatus.draft);
    final repository = LocalTourPackageRepository(packages: [published, draft]);
    expect(
      (await repository.getPublishedPackage('published'))?.id,
      'published',
    );
    expect(await repository.getPublishedPackage('draft'), isNull);
    expect(await repository.getPublishedPackage('missing'), isNull);
  });

  test(
    'archived packages remain hidden from published catalogue reads',
    () async {
      final archived = _package(
        id: 'archived',
        archiveStatus: TourArchiveStatus.archived,
      );
      final repository = LocalTourPackageRepository(packages: [archived]);
      expect(await repository.listPublishedPackages(), isEmpty);
      expect(await repository.getPublishedPackage('archived'), isNull);
    },
  );

  test('rejects duplicate stable IDs in local catalogue', () {
    final first = _package(id: 'same');
    final second = _package(id: 'same');
    expect(
      () => LocalTourPackageRepository(packages: [first, second]),
      throwsA(isA<TourValidationException>()),
    );
  });
}

TourPackage _package({
  required String id,
  int days = 3,
  int priceCents = 25000,
  List<String> categories = const ['culture'],
  String destinationId = 'ella',
  TourPackageStatus status = TourPackageStatus.published,
  TourArchiveStatus archiveStatus = TourArchiveStatus.active,
}) {
  final timestamp = DateTime.utc(2029, 1, 1);
  return TourPackage(
    id: id,
    title: 'Test fixture $id',
    nights: days - 1,
    categoryIds: categories,
    days: [
      for (var index = 0; index < days; index++)
        TourDay(
          dayNumber: index + 1,
          stops: index == 0
              ? [
                  TourStop(
                    id: 'stop-$id',
                    sequence: 1,
                    type: TourStopType.destinationVisit,
                    title: 'Catalog destination',
                    destinationId: destinationId,
                  ),
                ]
              : const [],
        ),
    ],
    pricing: TourPricing(samplePricePerTravellerCents: priceCents),
    version: 1,
    status: status,
    archiveStatus: archiveStatus,
    createdAt: timestamp,
    updatedAt: timestamp,
    publishedAt: status == TourPackageStatus.published ? timestamp : null,
  );
}
