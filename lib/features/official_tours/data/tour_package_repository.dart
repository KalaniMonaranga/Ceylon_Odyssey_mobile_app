import '../models/tour_filters.dart';
import '../models/tour_model_helpers.dart';
import '../models/tour_package.dart';

/// Read-only customer catalogue contract; a Firestore adapter can implement
/// this interface without exposing package administration to the app.
abstract interface class TourPackageRepository {
  Future<List<TourPackage>> listPublishedPackages({TourFilters? filters});

  Future<TourPackage?> getPublishedPackage(String packageId);
}

/// Local catalogue adapter for approved package data supplied by the host.
/// It deliberately starts empty and never creates demonstration packages.
class LocalTourPackageRepository implements TourPackageRepository {
  LocalTourPackageRepository({Iterable<TourPackage> packages = const []})
    : _packages = immutableList(packages) {
    final ids = <String>{};
    for (final package in _packages) {
      package.validate();
      if (!ids.add(package.id)) {
        throw TourValidationException(
          'Duplicate tour package ID "${package.id}".',
        );
      }
    }
  }

  final List<TourPackage> _packages;

  @override
  Future<List<TourPackage>> listPublishedPackages({
    TourFilters? filters,
  }) async {
    final effectiveFilters = filters ?? TourFilters();
    effectiveFilters.validate();
    return immutableList(
      _packages.where(
        (package) =>
            package.status == TourPackageStatus.published &&
            package.archiveStatus != TourArchiveStatus.archived &&
            effectiveFilters.matches(package),
      ),
    );
  }

  @override
  Future<TourPackage?> getPublishedPackage(String packageId) async {
    for (final package in _packages) {
      if (package.id == packageId &&
          package.status == TourPackageStatus.published &&
          package.archiveStatus != TourArchiveStatus.archived) {
        return package;
      }
    }
    return null;
  }
}

enum CatalogueOrigin { server, cache, bundled, offlineEmpty }

class Catalogue {
  const Catalogue(
    this.items, {
    this.origin = CatalogueOrigin.server,
    this.invalid = 0,
    this.syncPending = false,
  });
  final List<TourPackage> items;
  final CatalogueOrigin origin;
  final int invalid;
  final bool syncPending;
}

abstract interface class LiveTourRepository implements TourPackageRepository {
  Stream<Catalogue> watchCatalogue();
}
