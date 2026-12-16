import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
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
    this.wasEmpty,
    this.recordEmpty, {
    this.networkValidated,
    this.grace = const Duration(seconds: 3),
  });
  final Stream<TourRows> Function() source;
  final Future<bool> Function() wasEmpty;
  final Future<void> Function(bool) recordEmpty;
  final Duration grace;
  final Future<bool?> Function()? networkValidated;

  static Future<bool?> _validated() async {
    try {
      return await const MethodChannel('odyssey/network')
          .invokeMethod<bool>('validated');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  factory FirestoreTourRepository.forDatabase(FirebaseFirestore db) {
    final key =
        'tourEmpty.v1.${db.app.name}.${db.app.options.projectId}.${db.databaseId}';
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
      (empty) async {
        if (!await (await SharedPreferences.getInstance()).setBool(
          key,
          empty,
        )) {
          throw StateError('Unable to persist catalogue state');
        }
      },
      networkValidated: _validated,
    );
  }

  // Firestore sends an empty local snapshot before the first server result.
  @override
  Stream<Catalogue> watchCatalogue() async* {
    var serverEmpty = await wasEmpty();
    final controller = StreamController<Catalogue>();
    Timer? fallback;
    Timer? retry;
    StreamSubscription<TourRows>? subscription;
    Catalogue? last;
    bool stopped = false;
    int revision = 0;
    void clearTimer() {
      revision++;
      fallback?.cancel();
      fallback = null;
    }

    void showFallback(Catalogue? cached) {
      clearTimer();
      final current = revision;
      bool? previous;
      Future<void> check() async {
        final pending = networkValidated == null
            ? false
            : await networkValidated!() != false;
        if (stopped || revision != current) return;
        if (previous != pending) {
          previous = pending;
          controller.add(
            Catalogue(
              cached?.items ??
                  (serverEmpty ? const [] : IllustrativeTourFixtures.packages),
              origin: cached != null
                  ? CatalogueOrigin.cache
                  : serverEmpty
                  ? CatalogueOrigin.offlineEmpty
                  : CatalogueOrigin.bundled,
              invalid: cached?.invalid ?? 0,
              syncPending: pending,
            ),
          );
        }
        if (networkValidated != null) {
          fallback = Timer(const Duration(seconds: 5), check);
        }
      }

      fallback = Timer(grace, check);
    }

    void listen() {
      var reconnect = false;
      subscription = source().listen(
        (rows) {
          reconnect = false;
          clearTimer();
          if (!rows.cached && serverEmpty != rows.documents.isEmpty) {
            serverEmpty = rows.documents.isEmpty;
            unawaited(
              recordEmpty(serverEmpty).catchError((Object e) {
                if (!stopped) controller.addError(e);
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
          last = rows.documents.isEmpty
              ? null
              : Catalogue(List.unmodifiable(valid), invalid: invalid);
          if (rows.cached) {
            showFallback(last);
          } else {
            controller.add(last ?? const Catalogue([]));
          }
        },
        onError: (Object error, StackTrace trace) {
          clearTimer();
          reconnect =
              error is FirebaseException &&
              const {'unavailable', 'deadline-exceeded'}.contains(error.code);
          if (reconnect) {
            showFallback(last);
          } else {
            controller.addError(error, trace);
          }
        },
        onDone: () {
          if (reconnect) {
            retry = Timer(const Duration(seconds: 6), listen);
          } else {
            clearTimer();
            controller.close();
          }
        },
      );
    }

    controller.onListen = listen;
    controller.onCancel = () async {
      stopped = true;
      retry?.cancel();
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
