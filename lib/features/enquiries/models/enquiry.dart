import '../../../core/holiday.dart' show rates, convertCents;
import '../../official_tours/models/tour_model_helpers.dart';
import '../../official_tours/models/tour_package.dart';
import '../../official_tours/models/tour_pricing.dart';
import '../../profile/models/traveller_profile.dart';

typedef Json = Map<String, Object?>;

enum EnquiryStatus {
  submitted,
  underReview,
  approved,
  rejected,
  withdrawn;

  bool get canWithdraw => this == submitted || this == underReview;
  bool canReviewAs(EnquiryStatus next) =>
      this == submitted && next == underReview ||
      this == underReview && (next == approved || next == rejected);
}

void _check(bool valid, String field) {
  if (!valid) throw FormatException('Invalid enquiry field: $field');
}

DateTime calendarDay(DateTime d) => DateTime.utc(d.year, d.month, d.day);

class Contact {
  const Contact(
    this.fullName,
    this.email,
    this.phone,
    this.callingCode,
    this.countryOfResidence,
  );
  factory Contact.fromProfile(TravellerProfile profile, String code) => Contact(
    profile.fullName.trim(),
    profile.emailAddress,
    profile.phoneNumber,
    code,
    profile.homeCountry,
  );
  final String fullName, email, phone, callingCode, countryOfResidence;
  void validate() {
    _check(fullName.trim().length >= 2 && fullName.length <= 120, 'fullName');
    _check(
      email.length <= 254 &&
          RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email),
      'email',
    );
    _check(
      RegExp(r'^\+[1-9]\d{0,2}$').hasMatch(callingCode) &&
          phone.startsWith(callingCode) &&
          RegExp(r'^\+[1-9]\d{6,14}$').hasMatch(phone),
      'phone',
    );
    _check(
      countryOfResidence.trim().isNotEmpty && countryOfResidence.length <= 120,
      'countryOfResidence',
    );
  }

  Json toJson() => {
    'fullName': fullName,
    'email': email,
    'phone': phone,
    'callingCode': callingCode,
    'countryOfResidence': countryOfResidence,
  };
  factory Contact.fromJson(Json j) => Contact(
    requiredTourString(j, 'fullName'),
    requiredTourString(j, 'email'),
    requiredTourString(j, 'phone'),
    requiredTourString(j, 'callingCode'),
    requiredTourString(j, 'countryOfResidence'),
  );
}

/// Dates are inclusive UTC calendar days, independent of the device time zone.
class TravelDetails {
  const TravelDetails({
    required this.id,
    required this.ownerUid,
    required this.contact,
    required this.durationDays,
    required this.adults,
    required this.children,
    this.arrivalDate,
    this.departureDate,
    this.specialRequirements = '',
  });
  final String id, ownerUid, specialRequirements;
  final Contact contact;
  final int durationDays, adults, children;
  final DateTime? arrivalDate, departureDate;
  int get travellers => adults + children;

  void validate({required bool flexible, DateTime? submittingAt}) {
    contact.validate();
    _check(RegExp(r'^[A-Za-z0-9]{20}$').hasMatch(id), 'id');
    _check(ownerUid.trim().isNotEmpty && ownerUid.length <= 128, 'ownerUid');
    _check(
      adults >= 1 && adults <= 20 && children >= 0 && children <= 20,
      'travellers',
    );
    _check(durationDays >= 1 && durationDays <= 366, 'durationDays');
    _check(specialRequirements.length <= 2000, 'specialRequirements');
    final start = arrivalDate, end = departureDate;
    _check(flexible || (start != null && end != null), 'dates');
    for (final day in [start, end].whereType<DateTime>()) {
      _check(day.isUtc && day == calendarDay(day), 'calendar day');
      if (submittingAt != null) {
        _check(
          day.isAfter(submittingAt) &&
              day.difference(submittingAt).inDays < 4020,
          'future date',
        );
      }
    }
    if (start != null && end != null) {
      _check(
        !end.isBefore(start) &&
            end.difference(start).inDays < 366 &&
            (flexible || end.difference(start).inDays + 1 == durationDays),
        'date range',
      );
    }
  }

  Json toJson() => {
    'id': id,
    'ownerUid': ownerUid,
    'contact': contact.toJson(),
    'durationDays': durationDays,
    'adults': adults,
    'children': children,
    'arrivalDate': arrivalDate?.toIso8601String(),
    'departureDate': departureDate?.toIso8601String(),
    'specialRequirements': specialRequirements,
    'schemaVersion': 1,
  };
  factory TravelDetails.fromJson(Json j) {
    _check(requiredTourInt(j, 'schemaVersion') == 1, 'schemaVersion');
    return TravelDetails(
      id: requiredTourString(j, 'id'),
      ownerUid: requiredTourString(j, 'ownerUid'),
      contact: Contact.fromJson(tourJsonObject(j['contact'], 'contact')),
      durationDays: requiredTourInt(j, 'durationDays'),
      adults: requiredTourInt(j, 'adults'),
      children: requiredTourInt(j, 'children'),
      arrivalDate: j['arrivalDate'] == null
          ? null
          : tourTimestamp(j, 'arrivalDate'),
      departureDate: j['departureDate'] == null
          ? null
          : tourTimestamp(j, 'departureDate'),
      specialRequirements: optionalTourString(j, 'specialRequirements'),
    );
  }
}

/// A versioned static display rate, never a binding company quote.
class Estimate {
  const Estimate(
    this.usdUnitCents,
    this.provenance,
    this.currency,
    this.travellers,
  );
  final int usdUnitCents, travellers;
  final TourPriceProvenance provenance;
  final String currency;
  int get totalUsdCents => usdUnitCents * travellers;
  int get totalMinor => convertCents(totalUsdCents, currency);
  void validate() {
    _check(
      usdUnitCents > 0 &&
          usdUnitCents <= 100000000 &&
          travellers >= 1 &&
          travellers <= 40 &&
          rates.containsKey(currency),
      'estimate',
    );
  }

  Json toJson() => {
    'usdUnitCents': usdUnitCents,
    'provenance': provenance.name,
    'currency': currency,
    'rateSource': 'demo-v1',
    'rateScaled': rates[currency],
    'scale': 100,
    'rounding': 'halfUp',
    'unitMinor': convertCents(usdUnitCents, currency),
    'totalUsdCents': totalUsdCents,
    'totalMinor': totalMinor,
  };
  factory Estimate.fromJson(Json j, int travellers) {
    final result = Estimate(
      requiredTourInt(j, 'usdUnitCents'),
      tourEnumByName(TourPriceProvenance.values, j['provenance'], 'provenance'),
      requiredTourString(j, 'currency'),
      travellers,
    );
    result.validate();
    for (final entry in result.toJson().entries) {
      _check(
        j[entry.key] == entry.value &&
            (entry.value is! int || j[entry.key] is int),
        entry.key,
      );
    }
    return result;
  }
}

sealed class EnquiryDraft {
  const EnquiryDraft(this.details);
  final TravelDetails details;
  Json toJson();
  void validate({DateTime? submittingAt});
}

class TourApplication extends EnquiryDraft {
  const TourApplication(
    super.details,
    this.packageId,
    this.packageTitle,
    this.packageVersion,
    this.displayCurrency,
    this.pricingSnapshot,
  );
  final String packageId, packageTitle, displayCurrency;
  final int packageVersion;
  final Estimate? pricingSnapshot;
  factory TourApplication.forPackage(
    TravelDetails details,
    TourPackage tour,
    String currency,
  ) {
    _check(tour.durationDays == details.durationDays, 'package duration');
    final price = tour.pricing;
    price?.validate();
    return TourApplication(
      details,
      tour.id,
      tour.title,
      tour.version,
      currency,
      price == null
          ? null
          : Estimate(
              price.samplePricePerTravellerCents,
              price.provenance,
              currency,
              details.travellers,
            ),
    );
  }
  @override
  void validate({DateTime? submittingAt}) {
    details.validate(flexible: false, submittingAt: submittingAt);
    _check(
      RegExp(r'^[A-Za-z0-9_-]{1,128}$').hasMatch(packageId) &&
          packageVersion > 0 &&
          packageTitle.trim().isNotEmpty &&
          packageTitle.length <= 200 &&
          rates.containsKey(displayCurrency),
      'package',
    );
    final price = pricingSnapshot;
    if (price != null) {
      price.validate();
      _check(
        price.travellers == details.travellers &&
            price.currency == displayCurrency,
        'estimate',
      );
    }
  }

  @override
  Json toJson() => {
    ...details.toJson(),
    'packageId': packageId,
    'packageTitle': packageTitle,
    'packageVersion': packageVersion,
    'displayCurrency': displayCurrency,
    'pricingSnapshot': pricingSnapshot?.toJson(),
  };
  factory TourApplication.fromJson(Json j) {
    final d = TravelDetails.fromJson(j);
    return TourApplication(
      d,
      requiredTourString(j, 'packageId'),
      requiredTourString(j, 'packageTitle'),
      requiredTourInt(j, 'packageVersion'),
      requiredTourString(j, 'displayCurrency'),
      j['pricingSnapshot'] == null
          ? null
          : Estimate.fromJson(
              tourJsonObject(j['pricingSnapshot'], 'pricingSnapshot'),
              d.travellers,
            ),
    )..validate();
  }
}

class CustomTourRequest extends EnquiryDraft {
  const CustomTourRequest(
    super.details, {
    required this.flexibleDates,
    this.destinations = '',
    this.interests = '',
    this.activities = '',
    this.accommodationPreference = '',
    this.transportationPreference = '',
    this.budgetMinor,
    this.budgetCurrency,
  });
  final bool flexibleDates;
  final String destinations,
      interests,
      activities,
      accommodationPreference,
      transportationPreference;
  final int? budgetMinor;
  final String? budgetCurrency;
  @override
  void validate({DateTime? submittingAt}) {
    details.validate(flexible: flexibleDates, submittingAt: submittingAt);
    for (final value in [
      destinations,
      interests,
      activities,
      accommodationPreference,
      transportationPreference,
    ]) {
      _check(value.length <= 1000, 'preferences');
    }
    final amount = budgetMinor;
    _check(
      amount == null
          ? budgetCurrency == null
          : amount > 0 &&
                amount <= 1000000000000 &&
                rates.containsKey(budgetCurrency),
      'budget',
    );
  }

  @override
  Json toJson() => {
    ...details.toJson(),
    'flexibleDates': flexibleDates,
    'destinations': destinations,
    'interests': interests,
    'activities': activities,
    'accommodationPreference': accommodationPreference,
    'transportationPreference': transportationPreference,
    'budgetMinor': budgetMinor,
    'budgetCurrency': budgetCurrency,
  };
  factory CustomTourRequest.fromJson(Json j) {
    _check(j['flexibleDates'] is bool, 'flexibleDates');
    return CustomTourRequest(
      TravelDetails.fromJson(j),
      flexibleDates: j['flexibleDates'] as bool,
      destinations: optionalTourString(j, 'destinations'),
      interests: optionalTourString(j, 'interests'),
      activities: optionalTourString(j, 'activities'),
      accommodationPreference: optionalTourString(j, 'accommodationPreference'),
      transportationPreference: optionalTourString(
        j,
        'transportationPreference',
      ),
      budgetMinor: j['budgetMinor'] == null
          ? null
          : requiredTourInt(j, 'budgetMinor'),
      budgetCurrency: nullableTourString(j, 'budgetCurrency'),
    )..validate();
  }
}

/// Only server-confirmed records carry lifecycle metadata.
class Submission<T extends EnquiryDraft> {
  const Submission(this.request, this.status, this.createdAt, this.updatedAt);
  final T request;
  final EnquiryStatus status;
  final DateTime createdAt, updatedAt;
  Json toJson() => {
    ...request.toJson(),
    'status': status.name,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };
  factory Submission.fromJson(Json j, T Function(Json) decode) {
    final created = tourTimestamp(j, 'createdAt'),
        updated = tourTimestamp(j, 'updatedAt');
    _check(!updated.isBefore(created), 'updatedAt');
    return Submission(
      decode(j),
      tourEnumByName(EnquiryStatus.values, j['status'], 'status'),
      created,
      updated,
    );
  }
}
