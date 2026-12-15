import '../../official_tours/widgets/catalogue_notice.dart';
import '../../../core/holiday.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_state_views.dart';
import '../../destinations/viewmodels/destination_catalog_provider.dart';
import '../models/tour_catalog_search.dart';
import '../models/tour_filters.dart';
import '../models/tour_package.dart';
import '../viewmodels/tour_package_providers.dart';
import '../widgets/tour_package_card.dart';

class TourCatalogScreen extends ConsumerStatefulWidget {
  const TourCatalogScreen({super.key});

  @override
  ConsumerState<TourCatalogScreen> createState() => _TourCatalogScreenState();
}

class _TourCatalogScreenState extends ConsumerState<TourCatalogScreen> {
  final _searchController = TextEditingController();
  int? _durationDays;
  int? _maximumBudgetCents;
  final Set<String> _categoryIds = {};
  final Set<String> _destinationIds = {};

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _resetFilters() {
    setState(() {
      _searchController.clear();
      _durationDays = null;
      _maximumBudgetCents = null;
      _categoryIds.clear();
      _destinationIds.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final packages = ref.watch(publishedTourPackagesProvider);
    final destinations = ref.watch(destinationRepositoryProvider);

    return Scaffold(
      bottomNavigationBar: const CatalogueNotice(),
      appBar: AppBar(
        actions: const [CurrencyMenu()],
        title: const Text('Official tour packages'),
      ),
      body: packages.when(
        loading: () => const AppLoadingState(
          message: 'Loading published tour packages...',
        ),
        error: (error, stackTrace) => AppErrorState(
          title: 'Tour packages could not be loaded',
          message: 'Please try again. Your saved journeys are unaffected.',
          onRetry: () => ref.invalidate(catalogueProvider),
        ),
        data: (items) {
          final published = items
              .where(
                (package) =>
                    package.status == TourPackageStatus.published &&
                    package.archiveStatus != TourArchiveStatus.archived,
              )
              .toList(growable: false);
          if (published.isEmpty) {
            return AppEmptyState(
              title: 'Official tours are being prepared',
              message: 'Company-published itineraries will appear here when they are available.',
              icon: Icons.explore_outlined,
              actionLabel: 'Explore destinations',
              onAction: () => context.go('/explore'),
            );
          }

          final destinationNames = {
            for (final destinationId in published.expand(
              (package) => package.destinationIds,
            ))
              if (destinations.findById(destinationId) case final destination?)
                destinationId: destination.name,
          };
          final filters = TourFilters(
            minimumDurationDays: _durationDays,
            maximumDurationDays: _durationDays,
            maximumBudgetCents: _maximumBudgetCents,
            categoryIds: _categoryIds,
            destinationIds: _destinationIds,
          );
          final visiblePackages = published
              .where(filters.matches)
              .where(
                (package) => tourMatchesSearch(
                  package,
                  _searchController.text,
                  destinationNames: destinationNames,
                ),
              )
              .toList(growable: false);

          final durations =
              published.map((p) => p.durationDays).toSet().toList()..sort();
          final prices =
              published
                  .map((p) => p.pricing?.samplePricePerTravellerCents)
                  .whereType<int>()
                  .toSet()
                  .toList()
                ..sort();
          final categories =
              published.expand((p) => p.categoryIds).toSet().toList()..sort();
          final availableDestinationIds =
              published.expand((p) => p.destinationIds).toSet().toList()..sort(
                (a, b) => (destinationNames[a] ?? a).compareTo(
                  destinationNames[b] ?? b,
                ),
              );

          return LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 980
                  ? 3
                  : constraints.maxWidth >= 620
                  ? 2
                  : 1;
              final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
              final cardExtent = 540.0 * (textScale < 1 ? 1.0 : textScale);
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: CustomScrollView(
                    slivers: [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.screenPadding,
                            AppSpacing.medium,
                            AppSpacing.screenPadding,
                            AppSpacing.small,
                          ),
                          child: Text(
                            'Sri Lanka  ·  Demo prices and exchange rates per person',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: _CatalogueFilters(
                          searchController: _searchController,
                          durations: durations,
                          prices: prices,
                          categories: categories,
                          destinationIds: availableDestinationIds,
                          destinationNames: destinationNames,
                          selectedDuration: _durationDays,
                          selectedBudget: _maximumBudgetCents,
                          selectedCategories: _categoryIds,
                          selectedDestinations: _destinationIds,
                          onSearchChanged: (_) => setState(() {}),
                          onClearSearch: () {
                            _searchController.clear();
                            setState(() {});
                          },
                          onDurationChanged: (value) =>
                              setState(() => _durationDays = value),
                          onBudgetChanged: (value) =>
                              setState(() => _maximumBudgetCents = value),
                          onCategoryToggle: (id) => setState(() {
                            if (!_categoryIds.add(id)) _categoryIds.remove(id);
                          }),
                          onDestinationToggle: (id) => setState(() {
                            if (!_destinationIds.add(id)) {
                              _destinationIds.remove(id);
                            }
                          }),
                          onReset: _resetFilters,
                        ),
                      ),
                      if (visiblePackages.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: _NoSearchResults(onReset: _resetFilters),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.screenPadding,
                            AppSpacing.small,
                            AppSpacing.screenPadding,
                            AppSpacing.xLarge,
                          ),
                          sliver: columns == 1
                              ? SliverList.separated(
                                  itemCount: visiblePackages.length,
                                  itemBuilder: (context, index) =>
                                      TourPackageCard(
                                        package: visiblePackages[index],
                                        destinations: destinations,
                                      ),
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 16),
                                )
                              : SliverGrid.builder(
                                  itemCount: visiblePackages.length,
                                  gridDelegate:
                                      SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: columns,
                                        crossAxisSpacing: AppSpacing.medium,
                                        mainAxisSpacing: AppSpacing.medium,
                                        mainAxisExtent: cardExtent,
                                      ),
                                  itemBuilder: (context, index) =>
                                      TourPackageCard(
                                        package: visiblePackages[index],
                                        destinations: destinations,
                                      ),
                                ),
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _CatalogueFilters extends ConsumerWidget {
  const _CatalogueFilters({
    required this.searchController,
    required this.durations,
    required this.prices,
    required this.categories,
    required this.destinationIds,
    required this.destinationNames,
    required this.selectedDuration,
    required this.selectedBudget,
    required this.selectedCategories,
    required this.selectedDestinations,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onDurationChanged,
    required this.onBudgetChanged,
    required this.onCategoryToggle,
    required this.onDestinationToggle,
    required this.onReset,
  });

  final TextEditingController searchController;
  final List<int> durations;
  final List<int> prices;
  final List<String> categories;
  final List<String> destinationIds;
  final Map<String, String> destinationNames;
  final int? selectedDuration;
  final int? selectedBudget;
  final Set<String> selectedCategories;
  final Set<String> selectedDestinations;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<int?> onDurationChanged;
  final ValueChanged<int?> onBudgetChanged;
  final ValueChanged<String> onCategoryToggle;
  final ValueChanged<String> onDestinationToggle;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Card(
    margin: const EdgeInsets.fromLTRB(
      AppSpacing.screenPadding,
      AppSpacing.small,
      AppSpacing.screenPadding,
      AppSpacing.small,
    ),
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.medium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            key: const Key('tour-search-field'),
            controller: searchController,
            onChanged: onSearchChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              labelText: 'Search tours',
              hintText: 'Title, description or destination',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: searchController.text.isEmpty
                  ? null
                  : IconButton(
                      key: const Key('tour-search-clear'),
                      tooltip: 'Clear search',
                      onPressed: onClearSearch,
                      icon: const Icon(Icons.close),
                    ),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: AppSpacing.small),
          Wrap(
            spacing: AppSpacing.small,
            runSpacing: AppSpacing.small,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _FilterDropdown<int?>(
                key: const Key('tour-duration-filter'),
                label: 'Duration',
                value: selectedDuration,
                options: [
                  const _DropdownOption<int?>(null, 'Any duration'),
                  for (final days in durations)
                    _DropdownOption<int?>(
                      days,
                      '$days ${days == 1 ? 'day' : 'days'}',
                    ),
                ],
                onChanged: onDurationChanged,
              ),
              if (prices.isNotEmpty)
                _FilterDropdown<int?>(
                  key: const Key('tour-budget-filter'),
                  label: 'Maximum budget',
                  value: selectedBudget,
                  options: [
                    const _DropdownOption<int?>(null, 'Any budget'),
                    for (final price in prices)
                      _DropdownOption<int?>(
                        price,
                        'Up to ${money(price, currency(ref))}',
                      ),
                  ],
                  onChanged: onBudgetChanged,
                ),
              TextButton.icon(
                key: const Key('tour-filters-reset'),
                onPressed: onReset,
                icon: const Icon(Icons.restart_alt),
                label: const Text('Reset all filters'),
              ),
            ],
          ),
          if (categories.isNotEmpty || destinationIds.isNotEmpty)
            ExpansionTile(
              key: const Key('tour-facet-filters'),
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: AppSpacing.small),
              title: const Text('Category and destination'),
              subtitle: Text(
                selectedCategories.isEmpty && selectedDestinations.isEmpty
                    ? 'Optional filters'
                    : '${selectedCategories.length + selectedDestinations.length} selected',
              ),
              children: [
                if (categories.isNotEmpty) ...[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Category',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ),
                  Wrap(
                    spacing: AppSpacing.small,
                    children: [
                      for (final category in categories)
                        FilterChip(
                          label: Text(category),
                          selected: selectedCategories.contains(category),
                          onSelected: (_) => onCategoryToggle(category),
                        ),
                    ],
                  ),
                ],
                if (destinationIds.isNotEmpty) ...[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Destination',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ),
                  Wrap(
                    spacing: AppSpacing.small,
                    children: [
                      for (final destinationId in destinationIds)
                        FilterChip(
                          label: Text(
                            destinationNames[destinationId] ?? destinationId,
                          ),
                          selected: selectedDestinations.contains(
                            destinationId,
                          ),
                          onSelected: (_) => onDestinationToggle(destinationId),
                        ),
                    ],
                  ),
                ],
              ],
            ),
        ],
      ),
    ),
  );
}

class _DropdownOption<T> {
  const _DropdownOption(this.value, this.label);

  final T value;
  final String label;
}

class _FilterDropdown<T> extends StatelessWidget {
  const _FilterDropdown({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    super.key,
  });

  final String label;
  final T value;
  final List<_DropdownOption<T>> options;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButton<T>(
    value: value,
    hint: Text(label),
    underline: const SizedBox.shrink(),
    items: [
      for (final option in options)
        DropdownMenuItem<T>(value: option.value, child: Text(option.label)),
    ],
    onChanged: onChanged,
  );
}

class _NoSearchResults extends StatelessWidget {
  const _NoSearchResults({required this.onReset});

  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.large),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.search_off_outlined,
            size: 42,
            color: Theme.of(context).colorScheme.secondary,
          ),
          const SizedBox(height: AppSpacing.small),
          Text(
            'No tours match your search',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.xSmall),
          Text(
            'Try another search or reset your filters.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.small),
          FilledButton.tonal(
            onPressed: onReset,
            child: const Text('Reset search and filters'),
          ),
        ],
      ),
    ),
  );
}
