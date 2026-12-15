import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../favourites/viewmodels/favourites_view_model.dart';
import '../../favourites/widgets/favourite_action_feedback.dart';
import '../../../shared/widgets/app_state_views.dart';
import '../../destinations/models/destination.dart';
import '../../destinations/widgets/destination_card.dart';
import '../../destinations/viewmodels/destination_catalog_provider.dart';
import '../../official_tours/models/tour_package.dart';
import '../../official_tours/viewmodels/tour_package_providers.dart';
import '../../official_tours/widgets/tour_package_card.dart';
import '../viewmodels/home_view_model.dart';
import '../widgets/explore_category_card.dart';
import '../widgets/featured_destination_card.dart';
import '../widgets/home_section_title.dart';
import '../widgets/recommended_journey_card.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(homeViewModelProvider);
    final favourites = ref.watch(favouritesViewModelProvider);
    final favouriteIds = favourites.asData?.value ?? const <String>{};
    final viewModel = ref.read(homeViewModelProvider.notifier);
    final tourPackages = ref.watch(publishedTourPackagesProvider);
    final destinations = viewModel.visibleDestinations;
    final colors = Theme.of(context).colorScheme;

    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final maxWidth = constraints.maxWidth > 760
                ? 720.0
                : constraints.maxWidth;
            return SingleChildScrollView(
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenPadding,
                      AppSpacing.small,
                      AppSpacing.screenPadding,
                      AppSpacing.xLarge,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _WelcomeHeader(
                          onProfileTap: () => context.go('/profile'),
                        ),
                        const SizedBox(height: AppSpacing.large),
                        Text(
                          'Find your island story.',
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: AppSpacing.small),
                        Text(
                          'Ready-made Sri Lankan tours, with room to make the journey your own.',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: colors.onSurfaceVariant),
                        ),
                        const SizedBox(height: AppSpacing.large),
                        HomeSectionTitle(
                          title: 'Explore Our Tour Packages',
                          actionLabel: 'See all packages',
                          onAction: () => context.push('/tours'),
                        ),
                        const SizedBox(height: AppSpacing.xSmall),
                        Text(
                          'Browse complete itineraries and find a tour that suits your trip. Illustrative demos are clearly marked; prices are on request when not listed.',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: colors.onSurfaceVariant),
                        ),
                        const SizedBox(height: AppSpacing.medium),
                        _HomeTourPackages(packages: tourPackages),
                        const SizedBox(height: AppSpacing.medium),
                        _TailorMadeShortcut(
                          onTap: () => context.push('/tailor-made-request'),
                        ),
                        const SizedBox(height: AppSpacing.xLarge),
                        HomeSectionTitle(
                          title: 'Explore destinations',
                          actionLabel: 'See all',
                          onAction: () => _openExplore(
                            context,
                            state.searchQuery,
                            category: state.selectedCategory,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.small),
                        _DestinationSearchField(
                          controller: _searchController,
                          onChanged: viewModel.updateSearchQuery,
                          onSearch: () =>
                              _openExplore(context, _searchController.text),
                          onClear: () {
                            _searchController.clear();
                            viewModel.updateSearchQuery('');
                          },
                        ),
                        const SizedBox(height: AppSpacing.large),
                        FeaturedDestinationCard(
                          destination: viewModel.featuredDestination,
                          isFavourite: favouriteIds.contains(
                            viewModel.featuredDestination.id,
                          ),
                          favouritesEnabled: favourites.hasValue,
                          onFavouriteTap: () => toggleFavouriteWithFeedback(
                            context,
                            ref,
                            viewModel.featuredDestination.id,
                          ),
                          onExplore: () => _openDestination(
                            context,
                            viewModel.featuredDestination,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xLarge),
                        HomeSectionTitle(
                          title: state.selectedCategory == null
                              ? 'Popular destinations'
                              : '${state.selectedCategory!.label} in Sri Lanka',
                          actionLabel: 'See all',
                          onAction: () => _openExplore(
                            context,
                            state.searchQuery,
                            category: state.selectedCategory,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.medium),
                        if (destinations.isEmpty)
                          AppEmptyState(
                            title: 'No destinations found',
                            message: state.searchQuery.isNotEmpty
                                ? 'Try another destination name or clear your search.'
                                : 'More ${state.selectedCategory?.label.toLowerCase()} highlights will appear here.',
                            actionLabel: state.searchQuery.isNotEmpty
                                ? 'Clear search'
                                : 'Explore category',
                            onAction: state.searchQuery.isNotEmpty
                                ? () {
                                    _searchController.clear();
                                    viewModel.updateSearchQuery('');
                                  }
                                : () => _openExplore(
                                    context,
                                    '',
                                    category: state.selectedCategory,
                                  ),
                          )
                        else
                          SizedBox(
                            height: 240,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: destinations.length,
                              separatorBuilder: (context, index) =>
                                  const SizedBox(width: AppSpacing.medium),
                              itemBuilder: (context, index) {
                                final destination = destinations[index];
                                return DestinationCard(
                                  destination: destination,
                                  isFavourite: favouriteIds.contains(
                                    destination.id,
                                  ),
                                  favouritesEnabled: favourites.hasValue,
                                  onFavouriteTap: () =>
                                      toggleFavouriteWithFeedback(
                                        context,
                                        ref,
                                        destination.id,
                                      ),
                                  onTap: () =>
                                      _openDestination(context, destination),
                                );
                              },
                            ),
                          ),
                        const SizedBox(height: AppSpacing.xLarge),
                        const HomeSectionTitle(title: 'Explore by mood'),
                        const SizedBox(height: AppSpacing.medium),
                        SizedBox(
                          height: 96,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: viewModel.categories.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(width: AppSpacing.small),
                            itemBuilder: (context, index) {
                              final category = viewModel.categories[index];
                              return ExploreCategoryCard(
                                category: category,
                                isSelected: state.selectedCategory == category,
                                onTap: () => viewModel.selectCategory(category),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xLarge),
                        const HomeSectionTitle(title: 'Journeys to inspire'),
                        const SizedBox(height: AppSpacing.xSmall),
                        Text(
                          'Sample routes to help you start imagining.',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: colors.onSurfaceVariant),
                        ),
                        const SizedBox(height: AppSpacing.medium),
                        for (final journey
                            in viewModel.recommendedJourneys) ...[
                          RecommendedJourneyCard(
                            journey: journey,
                            onTap: () => context.go('/trips'),
                          ),
                          const SizedBox(height: AppSpacing.small),
                        ],
                        const SizedBox(height: AppSpacing.medium),
                        _JourneyPlanningCard(
                          onPlan: () => context.go('/trips'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _openExplore(
    BuildContext context,
    String query, {
    DestinationCategory? category,
  }) {
    final parameters = <String, String>{};
    if (query.trim().isNotEmpty) parameters['q'] = query.trim();
    if (category != null) parameters['category'] = category.name;
    final location = Uri(
      path: '/explore',
      queryParameters: parameters.isEmpty ? null : parameters,
    );
    context.go(location.toString());
  }

  void _openDestination(BuildContext context, Destination destination) {
    context.go('/explore/destinations/${destination.id}');
  }
}

class _WelcomeHeader extends StatelessWidget {
  const _WelcomeHeader({required this.onProfileTap});

  final VoidCallback onProfileTap;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primary,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Icon(
          Icons.explore,
          color: Theme.of(context).colorScheme.onPrimary,
          size: 25,
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'CEYLON ODYSSEY',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                letterSpacing: 1.1,
                fontWeight: FontWeight.w800,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Sri Lanka, at your own pace',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
      IconButton.filledTonal(
        tooltip: 'Profile',
        onPressed: onProfileTap,
        icon: const Icon(Icons.person_outline),
      ),
    ],
  );
}

class _DestinationSearchField extends StatelessWidget {
  const _DestinationSearchField({
    required this.controller,
    required this.onChanged,
    required this.onSearch,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onSearch;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    textInputAction: TextInputAction.search,
    onChanged: onChanged,
    onSubmitted: (value) => onSearch(),
    decoration: InputDecoration(
      hintText: 'Search destinations',
      prefixIcon: const Icon(Icons.search),
      suffixIcon: controller.text.isEmpty
          ? IconButton(
              tooltip: 'Search destinations',
              onPressed: onSearch,
              icon: const Icon(Icons.arrow_forward),
            )
          : IconButton(
              tooltip: 'Clear search',
              onPressed: onClear,
              icon: const Icon(Icons.close),
            ),
    ),
  );
}

class _JourneyPlanningCard extends StatelessWidget {
  const _JourneyPlanningCard({required this.onPlan});

  final VoidCallback onPlan;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.large),
      decoration: BoxDecoration(
        color: colors.primary,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.map_outlined, color: colors.onPrimary, size: 28),
          const SizedBox(height: AppSpacing.medium),
          Text(
            'Your journey, your way.',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: colors.onPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.small),
          Text(
            'Bring your favourite places together and start shaping a trip.',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: colors.onPrimary.withValues(alpha: 0.85)),
          ),
          const SizedBox(height: AppSpacing.large),
          FilledButton.tonalIcon(
            onPressed: onPlan,
            icon: const Icon(Icons.add_road),
            label: const Text('Start planning'),
          ),
        ],
      ),
    );
  }
}

class _HomeTourPackages extends ConsumerWidget {
  const _HomeTourPackages({required this.packages});

  final AsyncValue<List<TourPackage>> packages;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final destinations = ref.watch(destinationRepositoryProvider);
    return packages.when(
      loading: () => SizedBox(
        height: 180,
        child: Card(
          child: Center(
            child: Text(
              'Loading ready-made tour packages…',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ),
      ),
      error: (error, stackTrace) => SizedBox(
        height: 220,
        child: AppErrorState(
          title: 'Tour packages could not be loaded',
          message: 'Please try again. Your saved journeys are unaffected.',
          onRetry: () => ref.invalidate(publishedTourPackagesProvider),
        ),
      ),
      data: (items) {
        final available = items
            .where(
              (package) =>
                  package.status == TourPackageStatus.published &&
                  package.archiveStatus != TourArchiveStatus.archived,
            )
            .toList(growable: false);
        if (available.isEmpty) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.large),
              child: Row(
                children: [
                  const Icon(Icons.travel_explore_outlined),
                  const SizedBox(width: AppSpacing.medium),
                  Expanded(
                    child: Text(
                      'New ready-made tours are being prepared. Browse destinations or create a tailor-made enquiry draft.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final carouselHeight = 460.0 * (textScale < 1 ? 1.0 : textScale);
        return SizedBox(
          height: carouselHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: available.length,
            separatorBuilder: (context, index) =>
                const SizedBox(width: AppSpacing.medium),
            itemBuilder: (context, index) => SizedBox(
              width: 300,
              child: TourPackageCard(
                package: available[index],
                destinations: destinations,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TailorMadeShortcut extends StatelessWidget {
  const _TailorMadeShortcut({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.medium),
      child: Row(
        children: [
          Icon(
            Icons.edit_calendar_outlined,
            color: Theme.of(context).colorScheme.secondary,
          ),
          const SizedBox(width: AppSpacing.medium),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Looking for something different?',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  'Create a tailor-made holiday enquiry draft.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.small),
          FilledButton.tonal(
            onPressed: onTap,
            child: const Text('Plan a trip'),
          ),
        ],
      ),
    ),
  );
}
