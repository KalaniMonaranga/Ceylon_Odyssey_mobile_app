import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/illustrative_tour_fixtures.dart';
import '../data/tour_package_repository.dart';
import '../models/tour_package.dart';

final tourPackageRepositoryProvider = Provider<TourPackageRepository>(
  (ref) =>
      LocalTourPackageRepository(packages: IllustrativeTourFixtures.packages),
);

final publishedTourPackagesProvider = FutureProvider<List<TourPackage>>(
  (ref) => ref.watch(tourPackageRepositoryProvider).listPublishedPackages(),
);

final publishedTourPackageProvider =
    FutureProvider.family<TourPackage?, String>(
      (ref, packageId) => ref
          .watch(tourPackageRepositoryProvider)
          .getPublishedPackage(packageId),
    );
