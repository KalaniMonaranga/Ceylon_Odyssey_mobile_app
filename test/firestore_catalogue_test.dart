import '../tool/export_tours.dart' show exportTour;

import 'dart:async';

import 'package:ceylon_odyssey/features/official_tours/data/firestore_tour_repository.dart';
import 'package:ceylon_odyssey/features/official_tours/data/illustrative_tour_fixtures.dart';
import 'package:ceylon_odyssey/features/official_tours/data/tour_package_repository.dart';
import 'package:ceylon_odyssey/features/official_tours/viewmodels/tour_package_providers.dart';
import 'package:ceylon_odyssey/features/profile/data/traveller_profile_repository.dart';
import 'package:ceylon_odyssey/features/profile/models/traveller_profile.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Memory implements TravellerProfileStore {
  final data = <String, String>{};
  @override
  Future<void> write(String key, String value) async {
    data[key] = value;
  }

  @override
  Future<String?> read(String key) async => data[key];
  @override
  Future<void> remove(String key) async {
    data.remove(key);
  }
}

void main() {
  final tours = IllustrativeTourFixtures.packages;
  final tour = tours.first;
  final data = TourDocument.encode(tour);
  late StreamController<TourRows> events;
  late FirestoreTourRepository repository;
  late bool serverEmpty;
  setUp(() {
    serverEmpty = false;
    events = StreamController<TourRows>();
    repository = FirestoreTourRepository(
      () => events.stream,
      () async => serverEmpty,
      (empty) async {
        serverEmpty = empty;
      },
      grace: Duration.zero,
    );
  });
  tearDown(() {
    events.close();
  });
  test('Firestore timestamps, provenance, images and complete itineraries round trip', () {
    for (final item in tours) {
      final encoded = TourDocument.encode(item);
      expect(encoded['createdAt'], isA<Timestamp>());
      expect(TourDocument.decode(item.id, encoded).toJson(), item.toJson());
    }
    expect(() => TourDocument.decode('wrong', data), throwsFormatException);
    expect(
      () => TourDocument.decode(tour.id, {...data, 'durationDays': 1}),
      throwsFormatException,
    );
  });
  test('exclude drafts and archived data and report malformed rows without hiding valid ones', () async {
    events.add((
      cached: false,
      documents: {
        tour.id: data,
        'bad': {},
        'other': {...data, 'id': 'other', 'status': 'draft'},
        'old': {...data, 'id': 'old', 'archiveStatus': 'archived'},
      },
    ));
    final result = await repository.watchCatalogue().first;
    expect(result.invalid, 1);
    expect(result.items.single.id, tour.id);
  });
  test(
    'cold offline preview transitions to an intentionally empty server result',
    () async {
      final iterator = StreamIterator(repository.watchCatalogue());
      events.add((cached: true, documents: {}));
      expect(await iterator.moveNext(), isTrue);
      expect(iterator.current.origin, CatalogueOrigin.bundled);
      expect(iterator.current.items.length, 7);
      events.add((cached: false, documents: {}));
      await iterator.moveNext();
      expect(iterator.current.items, isEmpty);
      expect(iterator.current.origin, CatalogueOrigin.server);
      expect(serverEmpty, isTrue);
      events.add((cached: true, documents: {}));
      await iterator.moveNext();
      expect(iterator.current.origin, CatalogueOrigin.offlineEmpty);
      expect(iterator.current.items, isEmpty);
      await iterator.cancel();
    },
  );
  test(
    'previous confirmed empty catalogue never falls back to demos',
    () async {
      serverEmpty = true;
      events.add((cached: true, documents: {}));
      expect(await repository.listPublishedPackages(), isEmpty);
    },
  );
  test('cache, details and server refresh use just one stream', () async {
    final container = ProviderContainer(
      overrides: [tourPackageRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    final detail = publishedTourPackageProvider(tour.id);
    final sub = container.listen(detail, (_, _) {});
    addTearDown(sub.close);
    expect(container.read(publishedTourPackagesProvider).isLoading, isTrue);
    events.add((cached: true, documents: {tour.id: data}));
    expect(
      (await container.read(catalogueProvider.future)).origin,
      CatalogueOrigin.cache,
    );
    expect(container.read(detail).requireValue!.days.length, tour.durationDays);
    final done = Completer<void>();
    container.listen(catalogueProvider, (_, next) {
      if (next.value?.origin == CatalogueOrigin.server) {
        done.complete();
      }
    });
    events.add((cached: false, documents: {}));
    await done.future;
    expect(container.read(detail).requireValue, isNull);
    expect(container.read(publishedTourPackagesProvider).requireValue, isEmpty);
  });
  test('seed documents keep ordered package metadata and demo prices', () {
    for (final (index, item) in tours.indexed) {
      final raw = exportTour(item, index);
      expect(raw['displayOrder'], index);
      expect(raw['durationDays'], item.durationDays);
      expect(raw['exchangeRateLabel'], 'Demo exchange rates');
      expect(raw['transportation'], isNotEmpty);
      expect(raw['inclusions'], isNotEmpty);
      expect(raw['exclusions'], isNotEmpty);
      expect(TourDocument.decode(item.id, raw).toJson(), item.toJson());
    }
  });
  test('validated internet with unavailable Firestore warns until server sync', () async {
    final repo = FirestoreTourRepository(
      () => events.stream, () async => false, (_) async {},
      grace: Duration.zero, networkValidated: () async => true,
    );
    final iterator = StreamIterator(repo.watchCatalogue());
    events.addError(FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'));
    await iterator.moveNext();
    expect(iterator.current.origin, CatalogueOrigin.bundled);
    expect(iterator.current.syncPending, isTrue);
    events.add((cached: false, documents: {tour.id: data}));
    await iterator.moveNext();
    expect(iterator.current.origin, CatalogueOrigin.server);
    expect(iterator.current.syncPending, isFalse);
    await iterator.cancel();
  });
  test('initial cached rows do not flash a warning before server sync', () async {
    events.add((cached: true, documents: {tour.id: data}));
    events.add((cached: false, documents: {tour.id: data}));
    expect((await repository.watchCatalogue().first).origin, CatalogueOrigin.server);
  });
  test('permission errors cancel pending demo fallback', () async {
    events.add((cached: true, documents: {}));
    events.addError(
      FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
    );
    await expectLater(
      repository.watchCatalogue().first,
      throwsA(isA<FirebaseException>()),
    );
  });
  test('local profile keys do not expose account information across users or logout', () async {
    final store = _Memory();
    SharedPreferencesTravellerProfileRepository scope(String? id) =>
        SharedPreferencesTravellerProfileRepository(store: store, ownerUid: id);
    await scope('a').saveProfile(
      const TravellerProfile(
        fullName: 'Example Traveller',
        email: 'test@example.com',
        phoneNumber: '',
        homeCountry: '',
        introduction: '',
      ),
    );
    expect(await scope('b').loadProfile(), isNull);
    expect(await scope(null).loadProfile(), isNull);
    expect((await scope('a').loadProfile())?.fullName, 'Example Traveller');
  });
}
