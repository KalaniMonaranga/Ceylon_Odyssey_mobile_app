import '../../../core/models/geo_coordinates.dart';
import 'tour_model_helpers.dart';

enum TourAccommodationConfirmation { unconfirmed, confirmed }

/// Optional overnight lodging information; it is not a reservation.
class TourAccommodation {
  const TourAccommodation({
    required this.name,
    this.address = '',
    this.coordinates,
    this.imageReference,
    this.confirmation = TourAccommodationConfirmation.unconfirmed,
    this.externalMapUrl,
  });

  final String name;
  final String address;
  final GeoCoordinates? coordinates;
  final String? imageReference;
  final TourAccommodationConfirmation confirmation;
  final String? externalMapUrl;

  void validate() {
    if (name.trim().isEmpty) {
      throw const TourValidationException(
        'An accommodation needs a hotel or lodging name.',
      );
    }
    validateOptionalCoordinates(coordinates);
    validateOptionalHttpUrl(externalMapUrl, 'externalMapUrl');
  }

  Map<String, Object?> toJson() => {
    'name': name,
    'address': address,
    if (coordinates != null) 'coordinates': coordinates!.toJson(),
    if (imageReference != null) 'imageReference': imageReference,
    'confirmation': confirmation.name,
    if (externalMapUrl != null) 'externalMapUrl': externalMapUrl,
  };

  factory TourAccommodation.fromJson(Map<String, Object?> json) {
    final accommodation = TourAccommodation(
      name: requiredTourString(json, 'name'),
      address: optionalTourString(json, 'address'),
      coordinates: optionalTourCoordinates(json['coordinates']),
      imageReference: nullableTourString(json, 'imageReference'),
      confirmation: json['confirmation'] == null
          ? TourAccommodationConfirmation.unconfirmed
          : tourEnumByName(
              TourAccommodationConfirmation.values,
              json['confirmation'],
              'confirmation',
            ),
      externalMapUrl: nullableTourString(json, 'externalMapUrl'),
    );
    accommodation.validate();
    return accommodation;
  }
}
