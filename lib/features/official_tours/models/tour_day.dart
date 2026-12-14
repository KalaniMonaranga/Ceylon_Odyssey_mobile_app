import 'tour_accommodation.dart';
import 'tour_model_helpers.dart';
import 'tour_stop.dart';

/// A single itinerary day. Lodging is kept apart from the ordered stops.
class TourDay {
  TourDay({
    required this.dayNumber,
    this.title = '',
    this.description = '',
    Iterable<TourStop> stops = const [],
    this.overnightAccommodation,
  }) : stops = immutableList(stops);

  final int dayNumber;
  final String title;
  final String description;
  final List<TourStop> stops;
  final TourAccommodation? overnightAccommodation;

  void validate() {
    if (dayNumber < 1) {
      throw const TourValidationException('Tour days start at day one.');
    }
    final stopIds = <String>{};
    for (var index = 0; index < stops.length; index++) {
      final stop = stops[index];
      stop.validate();
      if (stop.sequence != index + 1) {
        throw TourValidationException(
          'Stops on day $dayNumber must have consecutive sequence numbers.',
        );
      }
      if (!stopIds.add(stop.id)) {
        throw TourValidationException('Duplicate stop ID "${stop.id}".');
      }
    }
    overnightAccommodation?.validate();
  }

  Map<String, Object?> toJson() => {
    'dayNumber': dayNumber,
    'title': title,
    'description': description,
    'stops': stops.map((stop) => stop.toJson()).toList(),
    if (overnightAccommodation != null)
      'overnightAccommodation': overnightAccommodation!.toJson(),
  };

  factory TourDay.fromJson(Map<String, Object?> json) {
    final rawStops = json['stops'];
    if (rawStops is! List) {
      throw const FormatException('"stops" must be a list.');
    }
    final day = TourDay(
      dayNumber: requiredTourInt(json, 'dayNumber'),
      title: optionalTourString(json, 'title'),
      description: optionalTourString(json, 'description'),
      stops: rawStops
          .map((stop) => TourStop.fromJson(tourJsonObject(stop, 'tour stop')))
          .toList(),
      overnightAccommodation: json['overnightAccommodation'] == null
          ? null
          : TourAccommodation.fromJson(
              tourJsonObject(json['overnightAccommodation'], 'accommodation'),
            ),
    );
    day.validate();
    return day;
  }
}
