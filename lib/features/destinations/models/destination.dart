import 'package:material_ui/material_ui.dart';

import '../../../core/models/geo_coordinates.dart';

enum DestinationCategory {
  beaches('Beaches', Icons.waves_outlined),
  mountains('Mountains', Icons.landscape_outlined),
  heritage('Heritage', Icons.account_balance_outlined),
  wildlife('Wildlife', Icons.pets_outlined),
  adventure('Adventure', Icons.hiking_outlined);

  const DestinationCategory(this.label, this.icon);

  final String label;
  final IconData icon;
}

class DestinationHighlight {
  const DestinationHighlight({required this.title, required this.description});

  final String title;
  final String description;
}

class Destination {
  const Destination({
    required this.id,
    required this.name,
    required this.location,
    required this.description,
    required this.overview,
    required this.imageAsset,
    required this.categories,
    required this.highlights,
    required this.travelTips,
    this.bestTimeToVisit,
    this.bestTimeSource,
    required this.informationSources,
    this.coordinates,
  });

  final String id;
  final String name;
  final String location;
  final String description;
  final String overview;
  final String imageAsset;
  final Set<DestinationCategory> categories;
  final List<DestinationHighlight> highlights;
  final List<String> travelTips;
  final String? bestTimeToVisit;
  final String? bestTimeSource;
  final List<String> informationSources;
  final GeoCoordinates? coordinates;
}
