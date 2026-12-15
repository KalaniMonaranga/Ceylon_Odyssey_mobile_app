import '../../authentication/viewmodels/auth_providers.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/traveller_profile_repository.dart';
import '../models/traveller_profile.dart';

final travellerProfileRepositoryProvider = Provider<TravellerProfileRepository>(
  (ref) => SharedPreferencesTravellerProfileRepository(
    ownerUid: ref.watch(authSessionProvider).asData?.value?.uid,
  ),
);

final travellerProfileViewModelProvider =
    AsyncNotifierProvider<TravellerProfileViewModel, TravellerProfile?>(
      TravellerProfileViewModel.new,
    );

class TravellerProfileViewModel extends AsyncNotifier<TravellerProfile?> {
  Future<void> _writeQueue = Future<void>.value();

  @override
  Future<TravellerProfile?> build() =>
      ref.watch(travellerProfileRepositoryProvider).loadProfile();

  Future<void> save(TravellerProfile profile) async {
    final previous = state.asData?.value;
    if (previous == null && !state.hasValue) {
      throw StateError('Traveller profile is not loaded.');
    }
    state = AsyncData(profile);
    final repository = ref.read(travellerProfileRepositoryProvider);
    final write = _writeQueue.then((_) => repository.saveProfile(profile));
    _writeQueue = write.catchError((Object _) {});
    try {
      await write;
    } catch (_) {
      if (identical(state.asData?.value, profile)) state = AsyncData(previous);
      rethrow;
    }
  }

  Future<void> reset() async {
    final previous = state.asData?.value;
    if (!state.hasValue) throw StateError('Traveller profile is not loaded.');
    state = const AsyncData(null);
    final repository = ref.read(travellerProfileRepositoryProvider);
    final write = _writeQueue.then((_) => repository.clearProfile());
    _writeQueue = write.catchError((Object _) {});
    try {
      await write;
    } catch (_) {
      if (state.asData?.value == null) state = AsyncData(previous);
      rethrow;
    }
  }

  Future<void> clearUnreadableProfile() async {
    final repository = ref.read(travellerProfileRepositoryProvider);
    final write = _writeQueue.then((_) => repository.clearProfile());
    _writeQueue = write.catchError((Object _) {});
    await write;
    state = const AsyncData(null);
  }
}
