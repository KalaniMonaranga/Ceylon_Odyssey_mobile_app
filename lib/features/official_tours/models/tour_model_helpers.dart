import '../../../core/models/geo_coordinates.dart';

String requiredTourString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('"$key" must be a non-empty string.');
  }
  return value;
}

String optionalTourString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) return '';
  if (value is! String) throw FormatException('"$key" must be a string.');
  return value;
}

String? nullableTourString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is! String) throw FormatException('"$key" must be a string.');
  return value;
}

int requiredTourInt(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! int) throw FormatException('"$key" must be an integer.');
  return value;
}

List<String> stringList(Object? value, String label) {
  if (value is! List || value.any((item) => item is! String)) {
    throw FormatException('"$label" must be a list of strings.');
  }
  return List<String>.unmodifiable(value.cast<String>());
}

Map<String, Object?> tourJsonObject(Object? value, String label) {
  if (value is! Map<String, dynamic>) {
    throw FormatException('"$label" must be an object.');
  }
  return Map<String, Object?>.from(value);
}

T tourEnumByName<T extends Enum>(List<T> values, Object? value, String label) {
  if (value is String) {
    for (final candidate in values) {
      if (candidate.name == value) return candidate;
    }
  }
  throw FormatException('"$label" has an unknown value.');
}

DateTime tourTimestamp(Map<String, Object?> json, String key) {
  final value = requiredTourString(json, key);
  try {
    return DateTime.parse(value).toUtc();
  } on FormatException {
    throw FormatException('"$key" must be a valid timestamp.');
  }
}

DateTime tourCalendarDate(Map<String, Object?> json, String key) {
  final value = requiredTourString(json, key);
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
  if (match == null) throw FormatException('"$key" must use YYYY-MM-DD.');
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final parsed = DateTime.utc(year, month, day);
  if (parsed.year != year || parsed.month != month || parsed.day != day) {
    throw FormatException('"$key" must be a real calendar date.');
  }
  return parsed;
}

String serializeTourCalendarDate(DateTime date) {
  final value = DateTime.utc(date.year, date.month, date.day);
  return '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}

GeoCoordinates? optionalTourCoordinates(Object? value) =>
    value == null ? null : GeoCoordinates.fromJson(value);

List<T> immutableList<T>(Iterable<T> values) => List<T>.unmodifiable(values);

void validateOptionalCoordinates(GeoCoordinates? coordinates) {
  if (coordinates != null && !coordinates.isValid) {
    throw const TourValidationException(
      'Coordinates are outside valid bounds.',
    );
  }
}

void validateOptionalHttpUrl(String? value, String label) {
  if (value == null) return;
  final uri = Uri.tryParse(value);
  if (uri == null ||
      !(uri.scheme == 'https' || uri.scheme == 'http') ||
      uri.host.isEmpty) {
    throw TourValidationException('$label must be an absolute HTTP(S) URL.');
  }
}

class TourValidationException implements Exception {
  const TourValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}
