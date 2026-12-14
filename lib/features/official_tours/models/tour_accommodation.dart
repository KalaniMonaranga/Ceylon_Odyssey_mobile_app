import '../../../core/models/geo_coordinates.dart';
import 'tour_model_helpers.dart';

/// Optional overnight lodging information; it is not a reservation.
class TourAccommodation {
  const TourAccommodation({
    required this.name,
    this.address = '',
    this.coordinates,
  });

  final String name;
  final String address;
  final GeoCoordinates? coordinates;

  void validate() {
    if (name.trim().isEmpty) {
      throw const TourValidationException(
        'An accommodation needs a hotel or lodging name.',
      );
    }
    validateOptionalCoordinates(coordinates);
  }

  Map<String, Object?> toJson() => {
    'name': name,
    'address': address,
    if (coordinates != null) 'coordinates': coordinates!.toJson(),
  };

  factory TourAccommodation.fromJson(Map<String, Object?> json) {
    final accommodation = TourAccommodation(
      name: requiredTourString(json, 'name'),
      address: optionalTourString(json, 'address'),
      coordinates: optionalTourCoordinates(json['coordinates']),
    );
    accommodation.validate();
    return accommodation;
  }
}
