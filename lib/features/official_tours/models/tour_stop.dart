import '../../../core/models/geo_coordinates.dart';
import 'tour_model_helpers.dart';

enum TourStopType { destinationVisit, activity }

/// One ordered place visit or activity in a company itinerary.
class TourStop {
  const TourStop({
    required this.id,
    required this.sequence,
    required this.type,
    required this.title,
    this.description = '',
    this.destinationId,
    this.coordinates,
    this.time,
    this.imageReference,
    this.externalMapUrl,
  });

  final String id;
  final int sequence;
  final TourStopType type;
  final String title;
  final String description;

  /// References the shared destination catalog when this stop matches a
  /// catalog destination. Other attractions can use a stable stop ID and
  /// optional coordinates without duplicating a destination record.
  final String? destinationId;
  final GeoCoordinates? coordinates;
  final String? time;

  /// Asset, storage object or remote media reference; may be absent.
  final String? imageReference;
  final String? externalMapUrl;

  void validate() {
    if (id.trim().isEmpty) {
      throw const TourValidationException('A tour stop needs a stable ID.');
    }
    if (sequence < 1) {
      throw const TourValidationException(
        'Tour stop sequence must start at one.',
      );
    }
    if (title.trim().isEmpty) {
      throw const TourValidationException('A tour stop needs a title.');
    }
    if (destinationId != null && destinationId!.trim().isEmpty) {
      throw const TourValidationException(
        'A destination reference cannot be empty.',
      );
    }
    validateOptionalCoordinates(coordinates);
    if (time != null && !_isValidTime(time!)) {
      throw const TourValidationException(
        'Use a valid 24-hour time, such as 09:30.',
      );
    }
    validateOptionalHttpUrl(externalMapUrl, 'externalMapUrl');
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'sequence': sequence,
    'type': type.name,
    'title': title,
    'description': description,
    if (destinationId != null) 'destinationId': destinationId,
    if (coordinates != null) 'coordinates': coordinates!.toJson(),
    if (time != null) 'time': time,
    if (imageReference != null) 'imageReference': imageReference,
    if (externalMapUrl != null) 'externalMapUrl': externalMapUrl,
  };

  factory TourStop.fromJson(Map<String, Object?> json) {
    final stop = TourStop(
      id: requiredTourString(json, 'id'),
      sequence: requiredTourInt(json, 'sequence'),
      type: tourEnumByName(TourStopType.values, json['type'], 'type'),
      title: requiredTourString(json, 'title'),
      description: optionalTourString(json, 'description'),
      destinationId: nullableTourString(json, 'destinationId'),
      coordinates: optionalTourCoordinates(json['coordinates']),
      time: nullableTourString(json, 'time'),
      imageReference: nullableTourString(json, 'imageReference'),
      externalMapUrl: nullableTourString(json, 'externalMapUrl'),
    );
    stop.validate();
    return stop;
  }
}

bool _isValidTime(String value) {
  final match = RegExp(r'^(\d{2}):(\d{2})$').firstMatch(value);
  if (match == null) return false;
  final hour = int.parse(match.group(1)!);
  final minute = int.parse(match.group(2)!);
  return hour < 24 && minute < 60;
}
