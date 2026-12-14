import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/personal_journey_repository.dart';
import '../models/personal_journey.dart';

final personalJourneyRepositoryProvider = Provider<PersonalJourneyRepository>(
  (ref) => SharedPreferencesPersonalJourneyRepository(),
);

final myTripsViewModelProvider =
    AsyncNotifierProvider<MyTripsViewModel, List<PersonalJourney>>(
      MyTripsViewModel.new,
    );

class MyTripsViewModel extends AsyncNotifier<List<PersonalJourney>> {
  Future<void> _writeQueue = Future<void>.value();

  @override
  Future<List<PersonalJourney>> build() =>
      ref.watch(personalJourneyRepositoryProvider).loadJourneys();

  Future<void> saveJourney(PersonalJourney journey) => _enqueue(() async {
    state = AsyncData(
      await ref.read(personalJourneyRepositoryProvider).saveJourney(journey),
    );
  });

  Future<void> deleteJourney(String journeyId) => _enqueue(() async {
    state = AsyncData(
      await ref
          .read(personalJourneyRepositoryProvider)
          .deleteJourney(journeyId),
    );
  });

  Future<void> addEntry(String journeyId, int dayNumber, JourneyEntry entry) =>
      _enqueue(() async {
        state = AsyncData(
          await ref
              .read(personalJourneyRepositoryProvider)
              .addEntry(journeyId, dayNumber, entry),
        );
      });

  Future<void> updateEntry(
    String journeyId,
    int dayNumber,
    JourneyEntry entry,
  ) => _enqueue(() async {
    state = AsyncData(
      await ref
          .read(personalJourneyRepositoryProvider)
          .updateEntry(journeyId, dayNumber, entry),
    );
  });

  Future<void> deleteEntry(String journeyId, int dayNumber, String entryId) =>
      _enqueue(() async {
        state = AsyncData(
          await ref
              .read(personalJourneyRepositoryProvider)
              .deleteEntry(journeyId, dayNumber, entryId),
        );
      });

  Future<void> reorderEntries(
    String journeyId,
    int dayNumber,
    int oldIndex,
    int newIndex,
  ) => _enqueue(() async {
    state = AsyncData(
      await ref
          .read(personalJourneyRepositoryProvider)
          .reorderEntries(journeyId, dayNumber, oldIndex, newIndex),
    );
  });

  Future<void> setAccommodation(
    String journeyId,
    int dayNumber,
    JourneyAccommodation? accommodation,
  ) => _enqueue(() async {
    state = AsyncData(
      await ref
          .read(personalJourneyRepositoryProvider)
          .setAccommodation(journeyId, dayNumber, accommodation),
    );
  });

  Future<void> restoreBackup() => _enqueue(() async {
    state = AsyncData(
      await ref.read(personalJourneyRepositoryProvider).restoreBackup(),
    );
  });

  Future<void> _enqueue(Future<void> Function() action) async {
    if (!state.hasValue) throw StateError('Journeys are not loaded.');
    final operation = _writeQueue.then((_) => action());
    _writeQueue = operation.catchError((Object _) {});
    await operation;
  }
}
