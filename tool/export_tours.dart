import 'dart:io';
import 'dart:convert';

import 'package:ceylon_odyssey/features/official_tours/data/illustrative_tour_fixtures.dart';
import 'package:ceylon_odyssey/features/official_tours/models/tour_package.dart';

void main() {
  final tours = IllustrativeTourFixtures.packages;
  if (tours.length != 7 ||
      tours.map((e) => e.id).toSet().length != 7 ||
      tours.fold<int>(0, (n, p) => n + p.durationDays) != 71) {
    throw StateError('Fixture manifest changed. Review the import.');
  }
  stdout.write(
    jsonEncode([
      for (final (index, tour) in tours.indexed) exportTour(tour, index),
    ]),
  );
}

Map<String, Object?> exportTour(TourPackage tour, int order) {
  tour.validate();
  if (tour.contentProvenance != TourContentProvenance.illustrativeDemo ||
      !tour.id.startsWith('demo-')) {
    throw StateError('Only demo content may be seeded');
  }
  return {
    ...tour.toJson(),
    'durationDays': tour.durationDays,
    'displayOrder': order,
    'exchangeRateLabel': 'Demo exchange rates',
  };
}
