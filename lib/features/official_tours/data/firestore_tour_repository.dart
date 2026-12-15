import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/tour_filters.dart';
import '../models/tour_package.dart';
import 'illustrative_tour_fixtures.dart';
import 'tour_package_repository.dart';

typedef TourRows = ({bool cached, Map<String, Map<String, dynamic>> documents});

class TourDocument {
  static Map<String, dynamic> encode(TourPackage tour) {
    tour.validate();
    return {
      ...tour.toJson(),
      'durationDays': tour.durationDays,
      'createdAt': Timestamp.fromDate(tour.createdAt),
      'updatedAt': Timestamp.fromDate(tour.updatedAt),
      if (tour.publishedAt != null)
        'publishedAt': Timestamp.fromDate(tour.publishedAt!),
    };
  }

  static TourPackage decode(String id, Map<String, dynamic> raw) {
    final data = Map<String, dynamic>.from(raw);
    if (data['id'] != id ||
        data['archiveStatus'] == null ||
        data['contentProvenance'] == null) {
      throw const FormatException('Missing or inconsistent tour identity');
    }
    for (final key in ['createdAt', 'updatedAt', 'publishedAt']) {
      if (data[key] case final Timestamp ts) {
        data[key] = ts.toDate().toUtc().toIso8601String();
      }
    }
    final tour = TourPackage.fromJson(data);
    if (data['durationDays'] != null &&
        data['durationDays'] != tour.durationDays) {
      throw const FormatException('Duration mismatch');
    }
    return tour;
  }
}

class FirestoreTourRepository implements LiveTourRepository {
  FirestoreTourRepository(
    this.source,
    this.hasSynced,
    this.recordSync, {
    this.grace = const Duration(seconds: 3),
  });
  final Stream<TourRows> Function() source;
  final Future<bool> Function() hasSynced;
  final Future<void> Function() recordSync;
  final Duration grace;

  factory FirestoreTourRepository.forDatabase(FirebaseFirestore db) {
    final key =
        'tourSync.v2.${db.app.name}.${db.app.options.projectId}.${db.databaseId}';
    return FirestoreTourRepository(
      () => db
          .collection('tourPackages')
          .where('status', isEqualTo: 'published')
          .where('archiveStatus', isEqualTo: 'active')
          .snapshots(includeMetadataChanges: true)
          .map(
            (snapshot) => (
              cached: snapshot.metadata.isFromCache,
              documents: {for (final doc in snapshot.docs) doc.id: doc.data()},
            ),
          ),
      () async => (await SharedPreferences.getInstance()).getBool(key) ?? false,
      () async {
        if (!await (await SharedPreferences.getInstance()).setBool(key, true)) {
          throw StateError('Unable to persist catalogue state');
        }
      },
    );
  }

  // Firestore sends an empty local snapshot before the first server result.
  // Only offer bundled examples after a grace period on a never-synced device.
  @override
  Stream<Catalogue> watchCatalogue() async* {
    var synced = await hasSynced();
    final controller = StreamController<Catalogue>();
    Timer? fallback;
    StreamSubscription<TourRows>? subscription;
    void clearTimer() {
      fallback?.cancel();
      fallback = null;
    }

    controller.onListen = () {
      subscription = source().listen(
        (rows) {
          if (rows.cached && rows.documents.isEmpty) {
            fallback ??= Timer(grace, () {
              controller.add(
                synced
                    ? const Catalogue([], origin: CatalogueOrigin.offlineEmpty)
                    : Catalogue(
                        IllustrativeTourFixtures.packages,
                        origin: CatalogueOrigin.bundled,
                      ),
              );
            });
            return;
          }
          clearTimer();
          if (!rows.cached && !synced) {
            synced = true;
            unawaited(
              recordSync().catchError((Object e) {
                if (!controller.isClosed) {
                  controller.addError(e);
                }
              }),
            );
          }
          final valid = <TourPackage>[];
          var invalid = 0;
          for (final entry in rows.documents.entries) {
            try {
              final tour = TourDocument.decode(entry.key, entry.value);
              if (tour.status == TourPackageStatus.published &&
                  tour.archiveStatus == TourArchiveStatus.active) {
                valid.add(tour);
              }
            } on Exception {
              invalid++;
            } on TypeError {
              invalid++;
            }
          }
          int order(TourPackage p) =>
              switch (rows.documents[p.id]?['displayOrder']) {
                final int i => i,
                _ => 999999,
              };
          valid.sort((a, b) {
            final byOrder = order(a).compareTo(order(b));
            return byOrder == 0 ? a.id.compareTo(b.id) : byOrder;
          });
          controller.add(
            Catalogue(
              List.unmodifiable(valid),
              origin: rows.cached
                  ? CatalogueOrigin.cache
                  : CatalogueOrigin.server,
              invalid: invalid,
            ),
          );
        },
        onError: (Object error, StackTrace trace) {
          clearTimer();
          controller.addError(error, trace);
        },
        onDone: () {
          clearTimer();
          controller.close();
        },
      );
    };
    controller.onCancel = () async {
      clearTimer();
      await subscription?.cancel();
    };
    yield* controller.stream;
  }

  @override
  Future<List<TourPackage>> listPublishedPackages({
    TourFilters? filters,
  }) async {
    final items = (await watchCatalogue().first).items;
    return filters == null
        ? items
        : List.unmodifiable(items.where(filters.matches));
  }

  @override
  Future<TourPackage?> getPublishedPackage(String packageId) async =>
      (await listPublishedPackages())
          .where((t) => t.id == packageId)
          .firstOrNull;
}
