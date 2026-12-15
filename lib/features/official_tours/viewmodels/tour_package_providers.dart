import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/illustrative_tour_fixtures.dart';
import '../data/tour_package_repository.dart';
import '../models/tour_package.dart';

final tourPackageRepositoryProvider = Provider<TourPackageRepository>(
  (ref) =>
      LocalTourPackageRepository(packages: IllustrativeTourFixtures.packages),
);

final catalogueProvider = StreamProvider<Catalogue>((ref) {
  final repo = ref.watch(tourPackageRepositoryProvider);
  if (repo is LiveTourRepository) {
    return repo.watchCatalogue();
  }
  return Stream.fromFuture(
    repo.listPublishedPackages().then((items) => Catalogue(items)),
  );
});
final publishedTourPackagesProvider = Provider<AsyncValue<List<TourPackage>>>(
  (ref) => ref.watch(catalogueProvider).whenData((state) => state.items),
);
final publishedTourPackageProvider = Provider.autoDispose
    .family<AsyncValue<TourPackage?>, String>(
      (ref, id) => ref
          .watch(publishedTourPackagesProvider)
          .whenData((items) => items.where((p) => p.id == id).firstOrNull),
    );
