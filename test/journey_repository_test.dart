import 'dart:convert';

import 'package:ceylon_odyssey/features/my_trips/data/personal_journey_repository.dart';
import 'package:ceylon_odyssey/features/my_trips/models/personal_journey.dart';
import 'package:ceylon_odyssey/features/my_trips/viewmodels/my_trips_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
// The in-memory async platform backs SharedPreferencesAsync in plugin tests.
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';

void main() {
  test('repository persists journeys and supports CRUD', () async {
    final store = _MemoryJourneyStore();
    final repository = SharedPreferencesPersonalJourneyRepository(store: store);
    final journey = _journey();

    expect(await repository.saveJourney(journey), [journey]);
    final reloaded = await SharedPreferencesPersonalJourneyRepository(
      store: store,
    ).loadJourneys();
    expect(reloaded.single.title, journey.title);

    final edited = journey.copyWith(title: 'Edited journey');
    expect(
      (await repository.saveJourney(edited)).single.title,
      'Edited journey',
    );
    expect(await repository.deleteJourney(journey.id), isEmpty);
  });

  test(
    'supports multiple visits, activities, accommodation and reordering',
    () async {
      final repository = SharedPreferencesPersonalJourneyRepository(
        store: _MemoryJourneyStore(),
      );
      await repository.saveJourney(_journey());
      await repository.addEntry(
        'journey-1',
        1,
        const JourneyEntry(
          id: 'visit-ella',
          type: JourneyEntryType.destinationVisit,
          destinationId: 'ella',
        ),
      );
      await repository.addEntry(
        'journey-1',
        1,
        const JourneyEntry(
          id: 'activity-walk',
          type: JourneyEntryType.activity,
          title: 'Morning walk',
        ),
      );
      await repository.addEntry(
        'journey-1',
        1,
        const JourneyEntry(
          id: 'visit-kandy',
          type: JourneyEntryType.destinationVisit,
          destinationId: 'kandy',
        ),
      );
      await repository.reorderEntries('journey-1', 1, 0, 2);
      await repository.setAccommodation(
        'journey-1',
        1,
        const JourneyAccommodation(name: 'Local stay', address: 'Main road'),
      );

      var saved = (await repository.loadJourneys()).single;
      expect(saved.days.first.entries.map((entry) => entry.id), [
        'activity-walk',
        'visit-kandy',
        'visit-ella',
      ]);
      expect(saved.days.first.accommodation?.name, 'Local stay');

      await repository.updateEntry(
        'journey-1',
        1,
        const JourneyEntry(
          id: 'activity-walk',
          type: JourneyEntryType.activity,
          title: 'Sunrise walk',
        ),
      );
      await repository.deleteEntry('journey-1', 1, 'visit-kandy');
      await repository.setAccommodation('journey-1', 1, null);
      saved = (await repository.loadJourneys()).single;
      expect(saved.days.first.entries.map((entry) => entry.id), [
        'activity-walk',
        'visit-ella',
      ]);
      expect(saved.days.first.entries.first.title, 'Sunrise walk');
      expect(saved.days.first.accommodation, isNull);
    },
  );

  test('storage failure preserves the last good primary value', () async {
    final store = _MemoryJourneyStore();
    final repository = SharedPreferencesPersonalJourneyRepository(store: store);
    await repository.saveJourney(_journey());
    final original =
        store.values[SharedPreferencesPersonalJourneyStore.storageKey];
    store.failPrimaryWrites = true;

    await expectLater(
      repository.saveJourney(_journey().copyWith(title: 'New title')),
      throwsA(isA<StateError>()),
    );
    expect(
      store.values[SharedPreferencesPersonalJourneyStore.storageKey],
      original,
    );
    expect(await repository.loadJourneys(), hasLength(1));
  });

  test('corrupt primary data offers and restores validated backup without silent overwrite', () async {
    final store = _MemoryJourneyStore();
    final repository = SharedPreferencesPersonalJourneyRepository(store: store);
    await repository.saveJourney(_journey());
    await repository.saveJourney(_journey().copyWith(title: 'Latest'));
    final key = SharedPreferencesPersonalJourneyStore.storageKey;
    store.values[key] = '{ corrupted';

    await expectLater(
      repository.loadJourneys(),
      throwsA(
        isA<JourneyRecoveryAvailableException>().having(
          (error) => error.recoveryJourneys.single.title,
          'previous saved title',
          'Central highlands',
        ),
      ),
    );
    expect(store.values[key], '{ corrupted');
    final restored = await repository.restoreBackup();
    expect(restored.single.title, 'Central highlands');
    expect(store.values[key], isNot('{ corrupted'));
    expect(
      store.values.containsKey(
        SharedPreferencesPersonalJourneyStore.backupStorageKey,
      ),
      isFalse,
    );
  });

  test(
    'primary read failure offers a valid backup without changing either copy',
    () async {
      final store = _MemoryJourneyStore();
      final repository = SharedPreferencesPersonalJourneyRepository(
        store: store,
      );
      await repository.saveJourney(_journey());
      await repository.saveJourney(_journey().copyWith(title: 'Latest'));
      final primaryKey = SharedPreferencesPersonalJourneyStore.storageKey;
      final backupKey = SharedPreferencesPersonalJourneyStore.backupStorageKey;
      final primaryBefore = store.values[primaryKey];
      final backupBefore = store.values[backupKey];
      store.failPrimaryReads = true;

      await expectLater(
        repository.loadJourneys(),
        throwsA(
          isA<JourneyRecoveryAvailableException>().having(
            (error) => error.recoveryJourneys.single.title,
            'recoverable journey title',
            'Central highlands',
          ),
        ),
      );
      expect(store.values[primaryKey], primaryBefore);
      expect(store.values[backupKey], backupBefore);
    },
  );

  test(
    'primary and backup read failures are reported without clearing data',
    () async {
      final store = _MemoryJourneyStore();
      final repository = SharedPreferencesPersonalJourneyRepository(
        store: store,
      );
      await repository.saveJourney(_journey());
      final primaryKey = SharedPreferencesPersonalJourneyStore.storageKey;
      final backupKey = SharedPreferencesPersonalJourneyStore.backupStorageKey;
      final primaryBefore = store.values[primaryKey];
      store.failPrimaryReads = true;
      store.failBackupReads = true;

      await expectLater(
        repository.loadJourneys(),
        throwsA(isA<JourneyStorageException>()),
      );
      expect(store.values[primaryKey], primaryBefore);
      expect(store.values.containsKey(backupKey), isFalse);
    },
  );

  test(
    'SharedPreferencesAsync adapter persists across repository instances',
    () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
      final firstRepository = SharedPreferencesPersonalJourneyRepository();
      await firstRepository.saveJourney(_journey());

      final reloaded = await SharedPreferencesPersonalJourneyRepository()
          .loadJourneys();
      expect(reloaded.single.id, 'journey-1');
      expect(reloaded.single.title, 'Central highlands');
      await SharedPreferencesAsync().clear();
    },
  );

  test('ViewModel CRUD survives provider recreation', () async {
    final repository = SharedPreferencesPersonalJourneyRepository(
      store: _MemoryJourneyStore(),
    );
    final first = ProviderContainer(
      overrides: [
        personalJourneyRepositoryProvider.overrideWithValue(repository),
      ],
    );
    await first.read(myTripsViewModelProvider.future);
    await first.read(myTripsViewModelProvider.notifier).saveJourney(_journey());
    expect(first.read(myTripsViewModelProvider).value, hasLength(1));
    first.dispose();

    final restarted = ProviderContainer(
      overrides: [
        personalJourneyRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(restarted.dispose);
    expect(await restarted.read(myTripsViewModelProvider.future), hasLength(1));
    await restarted
        .read(myTripsViewModelProvider.notifier)
        .deleteJourney('journey-1');
    expect(restarted.read(myTripsViewModelProvider).value, isEmpty);
  });

  test('unsupported data is not overwritten by attempted save', () async {
    final store = _MemoryJourneyStore()
      ..values[SharedPreferencesPersonalJourneyStore.storageKey] = jsonEncode({
        'schemaVersion': 87,
        'journeys': [],
      });
    final repository = SharedPreferencesPersonalJourneyRepository(store: store);
    final corrupted =
        store.values[SharedPreferencesPersonalJourneyStore.storageKey];
    await expectLater(
      repository.saveJourney(_journey()),
      throwsA(isA<JourneyStorageException>()),
    );
    expect(
      store.values[SharedPreferencesPersonalJourneyStore.storageKey],
      corrupted,
    );
  });
}

PersonalJourney _journey() => PersonalJourney.create(
  id: 'journey-1',
  title: 'Central highlands',
  startDate: DateTime.utc(2026, 2, 28),
  endDate: DateTime.utc(2026, 3, 1),
  now: DateTime.utc(2026, 1, 1),
);

class _MemoryJourneyStore implements PersonalJourneyStore {
  final Map<String, String> values = {};
  bool failPrimaryWrites = false;
  bool failPrimaryReads = false;
  bool failBackupReads = false;

  @override
  Future<String?> read(String key) async {
    if (key == SharedPreferencesPersonalJourneyStore.storageKey &&
        failPrimaryReads) {
      throw StateError('Simulated primary read failure.');
    }
    if (key == SharedPreferencesPersonalJourneyStore.backupStorageKey &&
        failBackupReads) {
      throw StateError('Simulated backup read failure.');
    }
    return values[key];
  }

  @override
  Future<void> write(String key, String value) async {
    if (failPrimaryWrites &&
        key == SharedPreferencesPersonalJourneyStore.storageKey) {
      throw StateError('Simulated local storage failure.');
    }
    values[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    values.remove(key);
  }
}
