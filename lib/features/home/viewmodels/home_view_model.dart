import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../destinations/viewmodels/destination_catalog_provider.dart';
import '../../destinations/models/destination.dart';
import '../data/home_content_repository.dart';
import '../models/home_content.dart';

final homeContentRepositoryProvider = Provider<HomeContentRepository>(
  (ref) => HomeContentRepository(ref.watch(destinationRepositoryProvider)),
);

final homeViewModelProvider = NotifierProvider<HomeViewModel, HomeState>(
  HomeViewModel.new,
);

class HomeState {
  const HomeState({this.searchQuery = '', this.selectedCategory});

  final String searchQuery;
  final DestinationCategory? selectedCategory;

  HomeState copyWith({
    String? searchQuery,
    DestinationCategory? selectedCategory,
    bool clearCategory = false,
  }) => HomeState(
    searchQuery: searchQuery ?? this.searchQuery,
    selectedCategory: clearCategory
        ? null
        : selectedCategory ?? this.selectedCategory,
  );
}

class HomeViewModel extends Notifier<HomeState> {
  @override
  HomeState build() => const HomeState();

  List<Destination> get destinations =>
      ref.read(homeContentRepositoryProvider).destinations;

  Destination get featuredDestination =>
      ref.read(homeContentRepositoryProvider).featuredDestination;

  List<DestinationCategory> get categories =>
      ref.read(homeContentRepositoryProvider).categories;

  List<RecommendedJourney> get recommendedJourneys =>
      ref.read(homeContentRepositoryProvider).recommendedJourneys;

  List<Destination> get visibleDestinations {
    final query = state.searchQuery.trim().toLowerCase();
    return destinations
        .where((destination) {
          final matchesQuery =
              query.isEmpty ||
              destination.name.toLowerCase().contains(query) ||
              destination.description.toLowerCase().contains(query);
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

  void selectCategory(DestinationCategory category) {
    state = state.copyWith(
      clearCategory: state.selectedCategory == category,
      selectedCategory: category,
    );
  }
}
