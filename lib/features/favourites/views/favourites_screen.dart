import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_state_views.dart';
import '../../destinations/viewmodels/destination_catalog_provider.dart';
import '../viewmodels/favourites_view_model.dart';
import '../widgets/favourite_action_feedback.dart';
import '../widgets/favourite_destination_tile.dart';

class FavouritesScreen extends ConsumerWidget {
  const FavouritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favourites = ref.watch(favouritesViewModelProvider);
    final destinations = ref.watch(destinationRepositoryProvider).destinations;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Favourites'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(34),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenPadding,
              0,
              AppSpacing.screenPadding,
              AppSpacing.small,
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Places you would like to remember',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      ),
      body: favourites.when(
        loading: () =>
            const AppLoadingState(message: 'Loading your favourites...'),
        error: (error, stackTrace) => AppErrorState(
          title: 'Favourites could not be loaded',
          message: 'Check your device storage and try again.',
          onRetry: () => ref.invalidate(favouritesViewModelProvider),
        ),
        data: (favouriteIds) {
          final savedDestinations = destinations
              .where((destination) => favouriteIds.contains(destination.id))
              .toList(growable: false);
          if (savedDestinations.isEmpty) {
            return AppEmptyState(
              title: 'Your island list starts here',
              message:
                  'Tap the heart on a destination to keep it close for later.',
              icon: Icons.favorite_border,
              actionLabel: 'Explore destinations',
              onAction: () => context.go('/explore'),
            );
          }

          return LayoutBuilder(
            builder: (context, constraints) => Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.screenPadding),
                  itemCount: savedDestinations.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: AppSpacing.medium),
                  itemBuilder: (context, index) {
                    final destination = savedDestinations[index];
                    return FavouriteDestinationTile(
                      destination: destination,
                      onTap: () => context.push(
                        '/explore/destinations/${destination.id}',
                      ),
                      onRemove: () => toggleFavouriteWithFeedback(
                        context,
                        ref,
                        destination.id,
                      ),
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
