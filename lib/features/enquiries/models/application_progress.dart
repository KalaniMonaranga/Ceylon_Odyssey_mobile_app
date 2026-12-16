import '../../../core/holiday.dart';
import '../../official_tours/models/tour_estimator.dart';
import '../../official_tours/models/tour_package.dart';
import 'enquiry.dart';

/// Incomplete local fields never go to Firestore. Only the validated model does.
class ApplicationProgress {
  ApplicationProgress(this.tour, this.uid, this.id);
  final TourPackage tour;
  final String uid, id;
  int adults = 1, children = 0;
  String name = '',
      email = '',
      country = '',
      code = '',
      phone = '',
      notes = '',
      currency = 'USD';
  DateTime? arrival;
  DateTime? get departure => arrival == null
      ? null
      : calendarDay(expectedTourEndDate(arrival!, tour.durationDays));
  int get total => adults + children;
  String get international => code + phone.replaceAll(RegExp(r'[ ()-]'), '');
  static DateTime get earliest {
    final local = calendarDay(DateTime.now());
    final utc = calendarDay(DateTime.now().toUtc());
    return (local.isAfter(utc) ? local : utc).add(const Duration(days: 1));
  }

  bool get validDates =>
      arrival != null &&
      !arrival!.isBefore(earliest) &&
      !arrival!.isAfter(calendarDay(planningLimit)) &&
      departure!.difference(DateTime.now().toUtc()).inDays < 4020;

  factory ApplicationProgress.start(
    TourPackage tour,
    String uid,
    String id,
    Uri uri,
  ) {
    final q = uri.queryParameters;
    final p = ApplicationProgress(tour, uid, id);
    p.adults = (int.tryParse(q['adults'] ?? '') ?? 1).clamp(1, 20);
    if (rates.containsKey(q['currency'])) p.currency = q['currency']!;
    final date = DateTime.tryParse(q['arrival'] ?? '');
    if (date != null) p.arrival = calendarDay(date);
    if (!p.validDates) p.arrival = null;
    return p;
  }
  factory ApplicationProgress.restore(TourPackage tour, Json data) {
    if (data['packageId'] != tour.id) throw const FormatException('Wrong tour');
    final p = ApplicationProgress(
      tour,
      data['ownerUid'] as String,
      data['id'] as String,
    );
    final c = data['contact'] as Json;
    p.name = c['fullName'] as String;
    p.email = c['email'] as String;
    p.country = c['countryOfResidence'] as String;
    p.code = c['callingCode'] as String;
    p.phone =
        c['national'] as String? ??
        (c['phone'] as String).substring(p.code.length);
    p.notes = data['specialRequirements'] as String;
    p.adults = data['adults'] as int;
    p.children = data['children'] as int;
    p.currency = data['displayCurrency'] as String;
    if (!rates.containsKey(p.currency) ||
        p.adults < 1 ||
        p.adults > 20 ||
        p.children < 0 ||
        p.children > 20 ||
        !RegExp(r'^[A-Za-z0-9]{20}$').hasMatch(p.id)) {
      throw const FormatException('Invalid draft');
    }
    if (data['arrivalDate'] case final String date) {
      p.arrival = DateTime.parse(date).toUtc();
    }
    return p;
  }
  Json toJson() => {
    'incomplete': true,
    'ownerUid': uid,
    'id': id,
    'packageId': tour.id,
    'arrivalDate': arrival?.toIso8601String(),
    'adults': adults,
    'children': children,
    'displayCurrency': currency,
    'specialRequirements': notes,
    'contact': {
      'fullName': name,
      'email': email,
      'countryOfResidence': country,
      'callingCode': code,
      'national': phone,
    },
  };

  TourApplication application() {
    if (!validDates) throw const FormatException('Choose a future arrival');
    final d = TravelDetails(
      id: id,
      ownerUid: uid,
      contact: Contact(
        name.trim(),
        email.trim(),
        international,
        code,
        country.trim(),
      ),
      durationDays: tour.durationDays,
      adults: adults,
      children: children,
      arrivalDate: arrival,
      departureDate: departure,
      specialRequirements: notes.trim(),
    );
    return TourApplication.forPackage(d, tour, currency)
      ..validate(submittingAt: DateTime.now().toUtc());
  }
}
