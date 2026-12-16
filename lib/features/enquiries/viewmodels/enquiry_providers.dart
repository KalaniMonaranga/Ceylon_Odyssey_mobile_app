import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firestore_database.dart';
import '../../authentication/viewmodels/auth_providers.dart';
import '../data/enquiry_repository.dart';
import '../models/enquiry.dart';

final _accountProvider = Provider.autoDispose<AccountScope>((ref) {
  final uid = ref.watch(authSessionProvider).asData?.value?.uid;
  if (uid == null) throw StateError('Sign in to access enquiries');
  final app = ref.watch(firestoreProvider).app;
  final auth = FirebaseAuth.instanceFor(app: app);
  final account = AccountScope(
    uid,
    () => auth.currentUser?.isAnonymous == false ? auth.currentUser?.uid : null,
    project: app.options.projectId,
  );
  account.check();
  return account;
});

final tourApplicationRepositoryProvider =
    Provider.autoDispose<TourApplicationRepository>(
      (ref) => FirestoreEnquiryRepository(
        ref.watch(firestoreProvider),
        applications,
        ref.watch(_accountProvider),
      ),
    );
final customTourRequestRepositoryProvider =
    Provider.autoDispose<CustomTourRequestRepository>(
      (ref) => FirestoreEnquiryRepository(
        ref.watch(firestoreProvider),
        customRequests,
        ref.watch(_accountProvider),
      ),
    );

final applicationDraftProvider = Provider.autoDispose(
  (ref) => LocalEnquiryDraft(applications, ref.watch(_accountProvider)),
);
final customDraftProvider = Provider.autoDispose(
  (ref) => LocalEnquiryDraft(customRequests, ref.watch(_accountProvider)),
);

// Key asynchronous state by UID so a new account cannot inherit previous data.
final _applicationsByOwner = FutureProvider.autoDispose
    .family<List<Submission<TourApplication>>, String>((ref, uid) {
      ref.watch(_accountProvider).check(uid);
      return ref.watch(tourApplicationRepositoryProvider).mine();
    });
final _requestsByOwner = FutureProvider.autoDispose
    .family<List<Submission<CustomTourRequest>>, String>((ref, uid) {
      ref.watch(_accountProvider).check(uid);
      return ref.watch(customTourRequestRepositoryProvider).mine();
    });
final myApplicationsProvider = Provider.autoDispose((ref) {
  final uid = ref.watch(authSessionProvider).asData?.value?.uid;
  return uid == null
      ? const AsyncData<List<Submission<TourApplication>>>([])
      : ref.watch(_applicationsByOwner(uid));
});
final myCustomRequestsProvider = Provider.autoDispose((ref) {
  final uid = ref.watch(authSessionProvider).asData?.value?.uid;
  return uid == null
      ? const AsyncData<List<Submission<CustomTourRequest>>>([])
      : ref.watch(_requestsByOwner(uid));
});

/// Persist the stable ID before sending. A lost acknowledgement leaves the
/// original draft available for reconciliation, even across process restarts.
class EnquiryActions<T extends EnquiryDraft> {
  EnquiryActions(this.repository, this.drafts, this.refresh);
  final EnquiryRepository<T> repository;
  final LocalEnquiryDraft<T> drafts;
  final void Function() refresh;

  Future<Submission<T>> submit(T draft) async {
    await drafts.save(draft);
    final saved = await repository.submit(draft);
    refresh();
    return saved;
  }

  Future<Submission<T>> withdraw(String id) async {
    final saved = await repository.withdraw(id);
    refresh();
    return saved;
  }
}

final applicationActionsProvider = Provider.autoDispose((ref) {
  final uid = ref.watch(_accountProvider).uid;
  return EnquiryActions(
    ref.watch(tourApplicationRepositoryProvider),
    ref.watch(applicationDraftProvider),
    () {
      if (ref.mounted) ref.invalidate(_applicationsByOwner(uid));
    },
  );
});

final customRequestActionsProvider = Provider.autoDispose((ref) {
  final uid = ref.watch(_accountProvider).uid;
  return EnquiryActions(
    ref.watch(customTourRequestRepositoryProvider),
    ref.watch(customDraftProvider),
    () {
      if (ref.mounted) ref.invalidate(_requestsByOwner(uid));
    },
  );
});

final packageActionsProvider = Provider.autoDispose
    .family<EnquiryActions<TourApplication>, String>((ref, id) {
      final account = ref.watch(_accountProvider);
      return EnquiryActions(
        ref.watch(tourApplicationRepositoryProvider),
        LocalEnquiryDraft(applications, account, packageId: id),
        () {
          if (ref.mounted) ref.invalidate(_applicationsByOwner(account.uid));
        },
      );
    });
