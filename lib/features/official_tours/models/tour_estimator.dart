import 'tour_model_helpers.dart';

int estimateTourTotalCents({
  required int pricePerTravellerCents,
  required int travellerCount,
}) {
  if (pricePerTravellerCents < 1) {
    throw const TourValidationException(
      'Price per traveller must be greater than zero.',
    );
  }
  if (travellerCount < 1) {
    throw const TourValidationException('At least one traveller is required.');
  }
  const maximumSupportedCents = 9007199254740991;
  if (pricePerTravellerCents > maximumSupportedCents ||
      travellerCount > maximumSupportedCents ||
      pricePerTravellerCents > maximumSupportedCents ~/ travellerCount) {
    throw const TourValidationException(
      'Estimated total exceeds the supported USD amount.',
    );
  }
  return pricePerTravellerCents * travellerCount;
}

DateTime expectedTourEndDate(DateTime startDate, int durationDays) {
  if (durationDays < 1) {
    throw const TourValidationException(
      'Tour duration must be at least one day.',
    );
  }
  return DateTime(
    startDate.year,
    startDate.month,
    startDate.day + durationDays - 1,
  );
}

bool isValidPreferredStartDate(DateTime? date, {DateTime? today}) {
  if (date == null) return false;
  final currentDate = today ?? DateTime.now();
  final selected = DateTime(date.year, date.month, date.day);
  final earliest = DateTime(
    currentDate.year,
    currentDate.month,
    currentDate.day,
  );
  return !selected.isBefore(earliest);
}
