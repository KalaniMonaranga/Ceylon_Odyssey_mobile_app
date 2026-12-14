import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_state_views.dart';
import '../../favourites/viewmodels/favourites_view_model.dart';
import '../../favourites/widgets/favourite_action_feedback.dart';
import '../../../shared/widgets/favourite_icon_button.dart';
import '../models/destination.dart';
import '../models/destination_actions.dart';
import '../viewmodels/destination_details_provider.dart';
import '../widgets/destination_highlight_tile.dart';
import '../widgets/destination_image.dart';

class DestinationDetailsScreen extends ConsumerWidget {
  const DestinationDetailsScreen({required this.destinationId, super.key});

  final String destinationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final destination = ref.watch(destinationDetailsProvider(destinationId));
    if (destination == null) {
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Back to Explore',
            onPressed: context.pop,
            icon: const Icon(Icons.arrow_back),
          ),
        ),
        body: const AppErrorState(
          title: 'Destination not found',
          message: 'This place is not in the local destination guide.',
        ),
      );
    }
    final favourites = ref.watch(favouritesViewModelProvider);
    final isFavourite =
        favourites.asData?.value.contains(destination.id) ?? false;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: Colors.white,
            leading: IconButton(
              tooltip: 'Back to Explore',
              onPressed: context.pop,
              style: IconButton.styleFrom(
                backgroundColor: Colors.black.withValues(alpha: 0.35),
              ),
              icon: const Icon(Icons.arrow_back),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FavouriteIconButton(
                  isFavourite: isFavourite,
                  enabled: favourites.hasValue,
                  filled: true,
                  onPressed: () =>
                      toggleFavouriteWithFeedback(context, ref, destination.id),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              title: Text(destination.name),
              titlePadding: const EdgeInsetsDirectional.only(
                start: 72,
                bottom: 18,
                end: 20,
              ),
              expandedTitleScale: 1.35,
              background: Stack(
                fit: StackFit.expand,
                children: [
                  DestinationImage(
                    assetPath: destination.imageAsset,
                    label: destination.name,
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x55000000),
                          Colors.transparent,
                          Color(0xC9001628),
                        ],
                        stops: [0, 0.45, 1],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenPadding,
              AppSpacing.large,
              AppSpacing.screenPadding,
              AppSpacing.large,
            ),
            sliver: SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 19,
                            color: Theme.of(context).colorScheme.secondary,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              destination.location,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.large),
                      _DetailsSectionTitle(title: 'Overview'),
                      const SizedBox(height: AppSpacing.small),
                      Text(
                        destination.overview,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      const SizedBox(height: AppSpacing.xLarge),
                      _DetailsSectionTitle(title: 'Highlights'),
                      const SizedBox(height: AppSpacing.small),
                      for (final highlight in destination.highlights) ...[
                        DestinationHighlightTile(highlight: highlight),
                        const SizedBox(height: AppSpacing.small),
                      ],
                      const SizedBox(height: AppSpacing.medium),
                      _DetailsSectionTitle(title: 'Travel tips'),
                      const SizedBox(height: AppSpacing.small),
                      for (final tip in destination.travelTips)
                        _TravelTip(tip: tip),
                      if (destination.bestTimeToVisit case final bestTime?) ...[
                        const SizedBox(height: AppSpacing.large),
                        _BestTimeCard(
                          bestTime: bestTime,
                          source: destination.bestTimeSource,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.large),
                      Text(
                        'Destination guide · Local demonstration content',
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Information references: ${destination.informationSources.join(' · ')}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.medium,
            AppSpacing.small,
            AppSpacing.medium,
            AppSpacing.small,
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: favourites.hasValue
                      ? () => toggleFavouriteWithFeedback(
                          context,
                          ref,
                          destination.id,
                        )
                      : null,
                  icon: Icon(
                    isFavourite ? Icons.favorite : Icons.favorite_border,
                  ),
                  label: Text(isFavourite ? 'Favourited' : 'Favourite'),
                ),
              ),
              const SizedBox(width: AppSpacing.small),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _runTripAction(context, ref, destination),
                  icon: const Icon(Icons.add_road),
                  label: const Text('Add to My Trips'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _runTripAction(
    BuildContext context,
    WidgetRef ref,
    Destination destination,
  ) async {
    final actions = ref.read(destinationTripActionsProvider);
    final outcome = await actions.addToMyTrips(destination);
    if (!context.mounted) return;

    final message = switch (outcome) {
      DestinationActionOutcome.completed =>
        '${destination.name} was added to My Trips.',
      DestinationActionOutcome.unavailable =>
        'Trip planning is not available yet. ${destination.name} was not added.',
    };
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class _DetailsSectionTitle extends StatelessWidget {
  const _DetailsSectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Text(
    title,
    style: Theme.of(context).textTheme.headlineSmall
        ?.copyWith(fontWeight: FontWeight.w600),
  );
}

class _TravelTip extends StatelessWidget {
  const _TravelTip({required this.tip});

  final String tip;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.check_circle_outline,
          size: 20,
          color: Theme.of(context).colorScheme.secondary,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(tip, style: Theme.of(context).textTheme.bodyMedium),
        ),
      ],
    ),
  );
}

class _BestTimeCard extends StatelessWidget {
  const _BestTimeCard({required this.bestTime, this.source});

  final String bestTime;
  final String? source;

  @override
  Widget build(BuildContext context) => Card(
    color: Theme.of(context).colorScheme.secondaryContainer,
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.medium),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.calendar_month_outlined,
            color: Theme.of(context).colorScheme.secondary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Best time to visit',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 5),
                Text(bestTime, style: Theme.of(context).textTheme.bodyMedium),
                if (source != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Source: $source',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
