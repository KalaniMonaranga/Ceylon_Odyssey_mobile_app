import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/destination.dart';
import 'destination_catalog_provider.dart';

final exploreViewModelProvider =
    NotifierProvider<ExploreViewModel, ExploreState>(ExploreViewModel.new);

class ExploreState {
  const ExploreState({this.searchQuery = '', this.selectedCategory});

  final String searchQuery;
  final DestinationCategory? selectedCategory;

  ExploreState copyWith({
    String? searchQuery,
    DestinationCategory? selectedCategory,
    bool clearCategory = false,
  }) => ExploreState(
    searchQuery: searchQuery ?? this.searchQuery,
    selectedCategory: clearCategory
        ? null
        : selectedCategory ?? this.selectedCategory,
  );
}

class ExploreViewModel extends Notifier<ExploreState> {
  @override
  ExploreState build() => const ExploreState();

  List<Destination> get destinations =>
      ref.read(destinationRepositoryProvider).destinations;

  List<DestinationCategory> get categories => [...DestinationCategory.values];

  List<Destination> get visibleDestinations {
    final query = state.searchQuery.trim().toLowerCase();
    return destinations
        .where((destination) {
          final matchesQuery =
              query.isEmpty ||
              destination.name.toLowerCase().contains(query) ||
              destination.location.toLowerCase().contains(query) ||
              destination.description.toLowerCase().contains(query) ||
              destination.overview.toLowerCase().contains(query);
          final matchesCategory =
              state.selectedCategory == null ||
              destination.categories.contains(state.selectedCategory);
          return matchesQuery && matchesCategory;
        })
        .toList(growable: false);
  }

  void updateSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void selectCategory(DestinationCategory? category) {
    state = state.copyWith(
      clearCategory: category == null || state.selectedCategory == category,
      selectedCategory: category,
    );
  }

  void initializeFromRoute({String? query, DestinationCategory? category}) {
    state = ExploreState(searchQuery: query ?? '', selectedCategory: category);
  }
}

DestinationCategory? destinationCategoryFromName(String? name) {
  for (final category in DestinationCategory.values) {
    if (category.name == name) return category;
  }
  return null;
}
