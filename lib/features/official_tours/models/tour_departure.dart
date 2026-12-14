import 'tour_model_helpers.dart';

/// Optional scheduled dates for receiving applications.
///
/// `acceptingApplications` does not represent seats, hotel availability, or a
/// confirmed booking.
class TourDeparture {
  const TourDeparture({
    required this.id,
    required this.departureDate,
    required this.returnDate,
    this.acceptingApplications = false,
  });

  final String id;
  final DateTime departureDate;
  final DateTime returnDate;
  final bool acceptingApplications;

  void validate({int? expectedDurationDays}) {
    if (id.trim().isEmpty) {
      throw const TourValidationException(
        'A scheduled departure needs a stable ID.',
      );
    }
    final start = DateTime.utc(
      departureDate.year,
      departureDate.month,
      departureDate.day,
    );
    final end = DateTime.utc(returnDate.year, returnDate.month, returnDate.day);
    if (end.isBefore(start)) {
      throw const TourValidationException(
        'Return date must be on or after departure date.',
      );
    }
    if (expectedDurationDays != null &&
        end.difference(start).inDays + 1 != expectedDurationDays) {
      throw const TourValidationException(
        'Scheduled departure dates must match the package duration.',
      );
    }
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'departureDate': serializeTourCalendarDate(departureDate),
    'returnDate': serializeTourCalendarDate(returnDate),
    'acceptingApplications': acceptingApplications,
  };

  factory TourDeparture.fromJson(Map<String, Object?> json) {
    final accepting = json['acceptingApplications'];
    if (accepting is! bool) {
      throw const FormatException('"acceptingApplications" must be a bool.');
    }
    final departure = TourDeparture(
      id: requiredTourString(json, 'id'),
      departureDate: tourCalendarDate(json, 'departureDate'),
      returnDate: tourCalendarDate(json, 'returnDate'),
      acceptingApplications: accepting,
    );
    departure.validate();
    return departure;
  }
}
