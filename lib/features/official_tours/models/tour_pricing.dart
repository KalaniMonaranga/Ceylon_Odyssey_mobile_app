import 'tour_model_helpers.dart';

/// Public catalogue pricing is a sample estimate per traveller, in USD cents.
class TourPricing {
  const TourPricing({
    required this.samplePricePerTravellerCents,
    this.note = '',
  });

  final int samplePricePerTravellerCents;
  final String note;

  static const currencyCode = 'USD';

  void validate() {
    if (samplePricePerTravellerCents <= 0) {
      throw const TourValidationException(
        'Sample price per traveller must be greater than zero.',
      );
    }
  }

  int estimatedTotalCents(int travellerCount) {
    validate();
    if (travellerCount < 1) {
      throw const TourValidationException(
        'At least one traveller is required to estimate a total.',
      );
    }
    return samplePricePerTravellerCents * travellerCount;
  }

  Map<String, Object?> toJson() => {
    'samplePricePerTravellerCents': samplePricePerTravellerCents,
    'currencyCode': currencyCode,
    'note': note,
  };

  factory TourPricing.fromJson(Map<String, Object?> json) {
    if (json['currencyCode'] != currencyCode) {
      throw const FormatException('Tour sample pricing must use USD.');
    }
    final pricing = TourPricing(
      samplePricePerTravellerCents: requiredTourInt(
        json,
        'samplePricePerTravellerCents',
      ),
      note: optionalTourString(json, 'note'),
    );
    pricing.validate();
    return pricing;
  }
}
