class GeoCoordinates {
  const GeoCoordinates({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;

  bool get isValid =>
      latitude.isFinite &&
      longitude.isFinite &&
      latitude >= -90 &&
      latitude <= 90 &&
      longitude >= -180 &&
      longitude <= 180;

  Map<String, Object> toJson() => {
    'latitude': latitude,
    'longitude': longitude,
  };

  factory GeoCoordinates.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Coordinates must be an object.');
    }
    final latitude = json['latitude'];
    final longitude = json['longitude'];
    if (latitude is! num || longitude is! num) {
      throw const FormatException('Coordinate values must be numbers.');
    }
    final coordinates = GeoCoordinates(
      latitude: latitude.toDouble(),
      longitude: longitude.toDouble(),
    );
    if (!coordinates.isValid) {
      throw const FormatException('Coordinates are outside valid bounds.');
    }
    return coordinates;
  }
}
