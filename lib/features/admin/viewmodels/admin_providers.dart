import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firestore_database.dart';
import '../data/admin_repository.dart';

final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => AdminRepository(ref.watch(firestoreProvider)),
);

final adminPackagesProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(adminRepositoryProvider).packages(),
);

final adminApplicationsProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(adminRepositoryProvider).applications(),
);

final adminCustomRequestsProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(adminRepositoryProvider).customRequests(),
);

class AdminDashboardSummary {
  const AdminDashboardSummary({
    required this.packages,
    required this.applications,
    required this.customRequests,
  });

  final int packages;
  final int applications;
  final int customRequests;
}

final adminDashboardSummaryProvider = FutureProvider.autoDispose((ref) async {
  final repository = ref.watch(adminRepositoryProvider);
  final packages = await repository.packages();
  final applications = await repository.applications();
  final customRequests = await repository.customRequests();
  return AdminDashboardSummary(
    packages: packages.length,
    applications: applications.length,
    customRequests: customRequests.length,
  );
});
