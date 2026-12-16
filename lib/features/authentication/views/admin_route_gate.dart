import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../admin/views/admin_dashboard_screen.dart';
import '../viewmodels/auth_providers.dart';

class AdminRouteGate extends ConsumerWidget {
  const AdminRouteGate({super.key, this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider);
    if (session.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final account = session.asData?.value;
    if (session.hasError || account == null || !account.canAccessAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Restricted area')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_outline, size: 48),
                SizedBox(height: 16),
                Text(
                  'Admin access is not available for this account.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }
    return child ?? const AdminDashboardScreen();
  }
}
