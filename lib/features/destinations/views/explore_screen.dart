import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../favourites/viewmodels/favourites_view_model.dart';
import '../../favourites/widgets/favourite_action_feedback.dart';
import '../widgets/destination_card.dart';
import '../models/destination.dart';
import '../viewmodels/explore_view_model.dart';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({this.initialQuery, this.initialCategory, super.key});

  final String? initialQuery;
  final DestinationCategory? initialCategory;

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.initialQuery ?? '');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncRouteFilters();
    });
  }

  @override
  void didUpdateWidget(covariant ExploreScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialQuery != widget.initialQuery ||
        oldWidget.initialCategory != widget.initialCategory) {
      _searchController.text = widget.initialQuery ?? '';
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncRouteFilters();
      });
    }
  }

  void _syncRouteFilters() {
    ref
        .read(exploreViewModelProvider.notifier)
        .initializeFromRoute(
          query: widget.initialQuery,
          category: widget.initialCategory,
        );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(exploreViewModelProvider);
    final favourites = ref.watch(favouritesViewModelProvider);
    final favouriteIds = favourites.asData?.value ?? const <String>{};
    final viewModel = ref.read(exploreViewModelProvider.notifier);
    final destinations = viewModel.visibleDestinations;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            AppSpacing.medium,
            AppSpacing.screenPadding,
            AppSpacing.medium,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'EXPLORE SRI LANKA',
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.secondary,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1,
                              ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Find your next place',
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.explore_outlined,
                    size: 30,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.medium),
              TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onChanged: viewModel.updateSearchQuery,
                decoration: InputDecoration(
                  hintText: 'Search destinations',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: state.searchQuery.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          onPressed: () {
                            _searchController.clear();
                            viewModel.updateSearchQuery('');
                          },
                          icon: const Icon(Icons.close),
                        ),
                ),
              ),
              const SizedBox(height: AppSpacing.medium),
              SizedBox(
                height: 42,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.small),
                      child: FilterChip(
                        label: const Text('All'),
                        selected: state.selectedCategory == null,
                        onSelected: (_) => viewModel.selectCategory(null),
                      ),
                    ),
                    for (final category in viewModel.categories)
                      Padding(
                        padding: const EdgeInsets.only(right: AppSpacing.small),
                        child: FilterChip(
                          avatar: Icon(category.icon, size: 18),
                          label: Text(category.label),
                          selected: state.selectedCategory == category,
                          onSelected: (_) => viewModel.selectCategory(category),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.medium),
              Row(
                children: [
                  Text(
                    state.selectedCategory?.label ?? 'All destinations',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  Text(
                    '${destinations.length} places',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.small),
              Expanded(
                child: destinations.isEmpty
                    ? _ExploreEmptyState(
                        onClear: () {
                          _searchController.clear();
                          viewModel.initializeFromRoute();
                        },
                      )
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          final columns = constraints.maxWidth >= 900
                              ? 4
                              : constraints.maxWidth >= 580
                              ? 3
                              : 2;
                          return GridView.builder(
                            padding: const EdgeInsets.only(
                              top: AppSpacing.small,
                              bottom: AppSpacing.medium,
                            ),
                            itemCount: destinations.length,
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: columns,
                                  crossAxisSpacing: AppSpacing.medium,
                                  mainAxisSpacing: AppSpacing.medium,
                                  mainAxisExtent: 238,
                                ),
                            itemBuilder: (context, index) {
                              final destination = destinations[index];
                              return DestinationCard(
                                width: double.infinity,
                                imageHeight: 116,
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
                                onTap: () => context.push(
                                  '/explore/destinations/${destination.id}',
                                ),
                              );
                            },
                          );
                        },
                      ),
              ),
              const SizedBox(height: AppSpacing.xSmall),
              Text(
                'Destination highlights are local demonstration content.',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExploreEmptyState extends StatelessWidget {
  const _ExploreEmptyState({required this.onClear});

  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.search_off_outlined,
            size: 32,
            color: Theme.of(context).colorScheme.secondary,
          ),
          const SizedBox(height: 6),
          Text(
            'No places found',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'Try another search or category.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 6),
          TextButton(onPressed: onClear, child: const Text('Clear filters')),
        ],
      ),
    ),
  );
}
