import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/tour_package_repository.dart';
import '../viewmodels/tour_package_providers.dart';

class CatalogueNotice extends ConsumerWidget {
  const CatalogueNotice({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(catalogueProvider);
    final state = value.asData?.value;
    if (state == null) {
      return const SizedBox.shrink();
    }
    final message = state.syncPending
        ? switch (state.origin) {
            CatalogueOrigin.cache =>
              'Cannot sync tours · Viewing saved tour data',
            CatalogueOrigin.bundled =>
              'Cannot sync tours · Local demo tours only',
            _ => 'Cannot sync tours · Retrying connection',
          }
        : switch (state.origin) {
            CatalogueOrigin.bundled =>
              'Offline preview · Local demo tours only',
            CatalogueOrigin.cache => 'Offline mode · Viewing saved tour data',
            CatalogueOrigin.offlineEmpty =>
              'Offline · No cached tours on this device',
            CatalogueOrigin.server => '',
          };
    if (message.isEmpty && state.invalid == 0) {
      return const SizedBox.shrink();
    }
    return Material(
      color: Theme.of(context).colorScheme.tertiaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Text(
          [
            if (message.isNotEmpty) message,
            if (state.invalid > 0) 'Some tour records could not be displayed.',
          ].join(' · '),
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onTertiaryContainer,
          ),
        ),
      ),
    );
  }
}
