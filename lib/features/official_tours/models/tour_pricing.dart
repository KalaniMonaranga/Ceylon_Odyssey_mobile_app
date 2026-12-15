import 'tour_model_helpers.dart';

enum TourPriceProvenance { illustrativeSample, companyApproved }

enum TourLkrPriceBasis { illustrativeSample, convertedFromUsd, companyApproved }

enum TourPriceRoundingBasis { halfUp, down, up }

/// LKR minor-unit amount. Conversions store an integer scaled exchange rate;
/// no floating-point arithmetic is used for money.
class TourLkrPricing {
  const TourLkrPricing({
    required this.amountMinorUnits,
    required this.basis,
    this.approvalSource,
    this.sourceUsdCents,
    this.exchangeRateLkrPerUsdScaled,
    this.exchangeRateScale,
    this.rateDate,
    this.roundingBasis,
  });

  final int amountMinorUnits;
  final TourLkrPriceBasis basis;
  final String? approvalSource;
  final int? sourceUsdCents;

  /// LKR per USD multiplied by [exchangeRateScale], e.g. 32500 at scale 100.
  final int? exchangeRateLkrPerUsdScaled;
  final int? exchangeRateScale;
  final DateTime? rateDate;
  final TourPriceRoundingBasis? roundingBasis;

  static const currencyCode = 'LKR';

  /// Calculates LKR minor units from the recorded USD minor units and rate.
  /// Rate is expressed as LKR per USD multiplied by [exchangeRateScale].
  int convertedAmountMinorUnits() {
    if (basis != TourLkrPriceBasis.convertedFromUsd ||
        sourceUsdCents == null ||
        exchangeRateLkrPerUsdScaled == null ||
        exchangeRateScale == null ||
        roundingBasis == null) {
      throw const TourValidationException(
        'This LKR price does not contain a conversion basis.',
      );
    }
    final numerator =
        BigInt.from(sourceUsdCents!) *
        BigInt.from(exchangeRateLkrPerUsdScaled!);
    final denominator = BigInt.from(exchangeRateScale!);
    final quotient = numerator ~/ denominator;
    final remainder = numerator.remainder(denominator);
    final rounded = switch (roundingBasis!) {
      TourPriceRoundingBasis.down => quotient,
      TourPriceRoundingBasis.up =>
        remainder == BigInt.zero ? quotient : quotient + BigInt.one,
      TourPriceRoundingBasis.halfUp =>
        remainder * BigInt.from(2) >= denominator
            ? quotient + BigInt.one
            : quotient,
    };
    return rounded.toInt();
  }

  void validate({int? packageUsdCents}) {
    if (amountMinorUnits <= 0) {
      throw const TourValidationException('LKR price must be positive.');
    }
    switch (basis) {
      case TourLkrPriceBasis.illustrativeSample:
        if (approvalSource != null ||
            sourceUsdCents != null ||
            exchangeRateLkrPerUsdScaled != null ||
            exchangeRateScale != null ||
            rateDate != null ||
            roundingBasis != null) {
          throw const TourValidationException(
            'Illustrative LKR pricing cannot claim a conversion or approval basis.',
          );
        }
      case TourLkrPriceBasis.companyApproved:
        if (approvalSource == null ||
            approvalSource!.trim().isEmpty ||
            sourceUsdCents != null ||
            exchangeRateLkrPerUsdScaled != null ||
            exchangeRateScale != null ||
            rateDate != null ||
            roundingBasis != null) {
          throw const TourValidationException(
            'Company-approved LKR pricing needs its approval source only.',
          );
        }
      case TourLkrPriceBasis.convertedFromUsd:
        if (sourceUsdCents == null ||
            sourceUsdCents! <= 0 ||
            packageUsdCents != null && sourceUsdCents != packageUsdCents ||
            exchangeRateLkrPerUsdScaled == null ||
            exchangeRateLkrPerUsdScaled! <= 0 ||
            exchangeRateScale == null ||
            exchangeRateScale! <= 0 ||
            rateDate == null ||
            roundingBasis == null ||
            approvalSource != null) {
          throw const TourValidationException(
            'Converted LKR pricing needs the matching USD amount, positive scaled rate, date and rounding basis.',
          );
        }
        if (amountMinorUnits != convertedAmountMinorUnits()) {
          throw const TourValidationException(
            'Converted LKR amount does not match its stored USD amount and rounding basis.',
          );
        }
    }
  }

  Map<String, Object?> toJson() => {
    'currencyCode': currencyCode,
    'amountMinorUnits': amountMinorUnits,
    'basis': basis.name,
    if (approvalSource != null) 'approvalSource': approvalSource,
    if (sourceUsdCents != null) 'sourceUsdCents': sourceUsdCents,
    if (exchangeRateLkrPerUsdScaled != null)
      'exchangeRateLkrPerUsdScaled': exchangeRateLkrPerUsdScaled,
    if (exchangeRateScale != null) 'exchangeRateScale': exchangeRateScale,
    if (rateDate != null) 'rateDate': serializeTourCalendarDate(rateDate!),
    if (roundingBasis != null) 'roundingBasis': roundingBasis!.name,
  };

  factory TourLkrPricing.fromJson(Map<String, Object?> json) {
    if (json['currencyCode'] != currencyCode) {
      throw const FormatException('Tour LKR pricing must use LKR.');
    }
    final value = TourLkrPricing(
      amountMinorUnits: requiredTourInt(json, 'amountMinorUnits'),
      basis: tourEnumByName(TourLkrPriceBasis.values, json['basis'], 'basis'),
      approvalSource: nullableTourString(json, 'approvalSource'),
      sourceUsdCents: json['sourceUsdCents'] == null
          ? null
          : requiredTourInt(json, 'sourceUsdCents'),
      exchangeRateLkrPerUsdScaled: json['exchangeRateLkrPerUsdScaled'] == null
          ? null
          : requiredTourInt(json, 'exchangeRateLkrPerUsdScaled'),
      exchangeRateScale: json['exchangeRateScale'] == null
          ? null
          : requiredTourInt(json, 'exchangeRateScale'),
      rateDate: json['rateDate'] == null
          ? null
          : tourCalendarDate(json, 'rateDate'),
      roundingBasis: json['roundingBasis'] == null
          ? null
          : tourEnumByName(
              TourPriceRoundingBasis.values,
              json['roundingBasis'],
              'roundingBasis',
            ),
    );
    value.validate();
    return value;
  }
}

/// Public catalogue pricing is a sample estimate per traveller, in USD cents.
class TourPricing {
  const TourPricing({
    required this.samplePricePerTravellerCents,
    this.note = '',
    this.provenance = TourPriceProvenance.illustrativeSample,
    this.lkrPricing,
    this.approvalSource,
  });

  final int samplePricePerTravellerCents;
  final String note;
  final TourPriceProvenance provenance;
  final TourLkrPricing? lkrPricing;
  final String? approvalSource;

  static const currencyCode = 'USD';

  void validate() {
    if (samplePricePerTravellerCents <= 0) {
      throw const TourValidationException(
        'Sample price per traveller must be greater than zero.',
      );
    }
    if (provenance == TourPriceProvenance.companyApproved &&
        (approvalSource == null || approvalSource!.trim().isEmpty)) {
      throw const TourValidationException(
        'Company-approved USD pricing needs an approval source.',
      );
    }
    if (provenance == TourPriceProvenance.illustrativeSample &&
        approvalSource != null) {
      throw const TourValidationException(
        'Illustrative USD pricing cannot claim a company approval source.',
      );
    }
    lkrPricing?.validate(packageUsdCents: samplePricePerTravellerCents);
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
    'provenance': provenance.name,
    if (approvalSource != null) 'approvalSource': approvalSource,
    if (lkrPricing != null) 'lkrPricing': lkrPricing!.toJson(),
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
      provenance: json['provenance'] == null
          ? TourPriceProvenance.illustrativeSample
          : tourEnumByName(
              TourPriceProvenance.values,
              json['provenance'],
              'provenance',
            ),
      lkrPricing: json['lkrPricing'] == null
          ? null
          : TourLkrPricing.fromJson(
              tourJsonObject(json['lkrPricing'], 'lkrPricing'),
            ),
      approvalSource: nullableTourString(json, 'approvalSource'),
    );
    pricing.validate();
    return pricing;
  }
}
