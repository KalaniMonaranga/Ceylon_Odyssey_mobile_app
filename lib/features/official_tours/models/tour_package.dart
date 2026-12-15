import 'tour_day.dart';
import 'tour_departure.dart';
import 'tour_model_helpers.dart';
import 'tour_pricing.dart';

enum TourPackageStatus { draft, published, unpublished }

enum TourContentProvenance { illustrativeDemo, companyApproved }

enum TourArchiveStatus { active, archived }

/// Company-owned package catalogue data, separate from customer journeys.
class TourPackage {
  TourPackage({
    required this.id,
    required this.title,
    required this.nights,
    required Iterable<TourDay> days,
    required Iterable<String> categoryIds,
    required this.version,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.coverImageReference,
    this.transportation = '',
    this.inclusions = '',
    this.exclusions = '',
    this.summary = '',
    this.description = '',
    this.pricing,
    Iterable<TourDeparture> departures = const [],
    this.publishedAt,
    this.contentProvenance = TourContentProvenance.illustrativeDemo,
    this.archiveStatus = TourArchiveStatus.active,
    this.whatsAppEnquiryContext,
  }) : days = immutableList(days),
       categoryIds = immutableList(categoryIds),
       departures = immutableList(departures);

  final String id;
  final String title;
  final String? coverImageReference;
  final String transportation;
  final String inclusions;
  final String exclusions;

  String get overview => [
    description,
    if (transportation.isNotEmpty && !inclusions.contains(transportation))
      'Transport · $transportation',
    if (inclusions.isNotEmpty) 'Included · $inclusions',
    if (exclusions.isNotEmpty) 'Excluded · $exclusions',
  ].where((part) => part.isNotEmpty).join('\n\n');
  final String summary;
  final String description;

  /// Duration is defined by the number of ordered itinerary days; no fixed
  /// package-duration templates or personal-journey limit apply.
  final List<TourDay> days;

  /// Number of overnight stays is explicit because a package may not use a
  /// simple `days - 1` lodging schedule.
  final int nights;
  final List<String> categoryIds;
  final TourPricing? pricing;
  final List<TourDeparture> departures;
  final int version;
  final TourPackageStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? publishedAt;
  final TourContentProvenance contentProvenance;
  final TourArchiveStatus archiveStatus;
  final String? whatsAppEnquiryContext;

  String? get contentLabel =>
      contentProvenance == TourContentProvenance.illustrativeDemo
      ? 'Illustrative demo only'
      : null;

  int get durationDays => days.length;

  List<String> get destinationIds => immutableList(
    days
        .expand((day) => day.stops)
        .map((stop) => stop.destinationId)
        .whereType<String>()
        .toSet(),
  );

  void validate() {
    if (id.trim().isEmpty) {
      throw const TourValidationException('A tour package needs a stable ID.');
    }
    if (title.trim().isEmpty) {
      throw const TourValidationException('A tour package needs a title.');
    }
    if (days.isEmpty) {
      throw const TourValidationException(
        'A tour package needs at least one itinerary day.',
      );
    }
    if (nights < 0) {
      throw const TourValidationException('Tour nights cannot be negative.');
    }
    if (version < 1) {
      throw const TourValidationException('Package version starts at one.');
    }
    if (updatedAt.toUtc().isBefore(createdAt.toUtc())) {
      throw const TourValidationException(
        'Package updated time cannot be before its created time.',
      );
    }
    if (categoryIds.any((category) => category.trim().isEmpty) ||
        categoryIds.toSet().length != categoryIds.length) {
      throw const TourValidationException(
        'Package category IDs must be non-empty and unique.',
      );
    }
    if (status == TourPackageStatus.published) {
      if (publishedAt == null) {
        throw const TourValidationException(
          'A published package needs a publication timestamp.',
        );
      }
    }
    pricing?.validate();
    if (whatsAppEnquiryContext != null &&
        whatsAppEnquiryContext!.trim().isEmpty) {
      throw const TourValidationException(
        'WhatsApp enquiry context must be omitted or contain text.',
      );
    }
    if (contentProvenance == TourContentProvenance.illustrativeDemo &&
        pricing != null &&
        pricing!.provenance != TourPriceProvenance.illustrativeSample) {
      throw const TourValidationException(
        'Illustrative packages can only contain illustrative sample pricing.',
      );
    }

    final dayNumbers = <int>{};
    final stopIds = <String>{};
    for (var index = 0; index < days.length; index++) {
      final day = days[index];
      day.validate();
      if (day.dayNumber != index + 1 || !dayNumbers.add(day.dayNumber)) {
        throw const TourValidationException(
          'Package itinerary days must be consecutive, starting at day one.',
        );
      }
      for (final stop in day.stops) {
        if (!stopIds.add(stop.id)) {
          throw TourValidationException('Duplicate tour stop ID "${stop.id}".');
        }
      }
    }

    final departureIds = <String>{};
    for (final departure in departures) {
      departure.validate(expectedDurationDays: durationDays);
      if (!departureIds.add(departure.id)) {
        throw TourValidationException(
          'Duplicate scheduled departure ID "${departure.id}".',
        );
      }
    }
  }

  Map<String, Object?> toJson() => {
    'schemaVersion': 2,
    'id': id,
    'title': title,
    if (coverImageReference != null) 'coverImageReference': coverImageReference,
    if (transportation.isNotEmpty) 'transportation': transportation,
    if (inclusions.isNotEmpty) 'inclusions': inclusions,
    if (exclusions.isNotEmpty) 'exclusions': exclusions,
    'summary': summary,
    'description': description,
    'days': days.map((day) => day.toJson()).toList(),
    'nights': nights,
    'categoryIds': categoryIds,
    if (pricing != null) 'pricing': pricing!.toJson(),
    'departures': departures.map((departure) => departure.toJson()).toList(),
    'version': version,
    'status': status.name,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
    if (publishedAt != null)
      'publishedAt': publishedAt!.toUtc().toIso8601String(),
    'contentProvenance': contentProvenance.name,
    'archiveStatus': archiveStatus.name,
    if (whatsAppEnquiryContext != null)
      'whatsAppEnquiryContext': whatsAppEnquiryContext,
  };

  factory TourPackage.fromJson(Map<String, Object?> json) {
    final schemaVersion = json['schemaVersion'];
    if (schemaVersion != 1 && schemaVersion != 2) {
      throw FormatException(
        'Unsupported tour package schema version: ${json['schemaVersion']}.',
      );
    }
    final rawDays = json['days'];
    final rawDepartures = json['departures'] ?? const [];
    if (rawDays is! List) {
      throw const FormatException('"days" must be a list.');
    }
    if (rawDepartures is! List) {
      throw const FormatException('"departures" must be a list.');
    }
    final pricing = json['pricing'] == null
        ? null
        : TourPricing.fromJson(tourJsonObject(json['pricing'], 'pricing'));
    final package = TourPackage(
      id: requiredTourString(json, 'id'),
      title: requiredTourString(json, 'title'),
      coverImageReference: nullableTourString(json, 'coverImageReference'),
      transportation: optionalTourString(json, 'transportation'),
      inclusions: optionalTourString(json, 'inclusions'),
      exclusions: optionalTourString(json, 'exclusions'),
      summary: optionalTourString(json, 'summary'),
      description: optionalTourString(json, 'description'),
      days: rawDays
          .map((day) => TourDay.fromJson(tourJsonObject(day, 'tour day')))
          .toList(),
      nights: requiredTourInt(json, 'nights'),
      categoryIds: stringList(json['categoryIds'], 'categoryIds'),
      pricing: pricing,
      departures: rawDepartures
          .map(
            (departure) => TourDeparture.fromJson(
              tourJsonObject(departure, 'tour departure'),
            ),
          )
          .toList(),
      version: requiredTourInt(json, 'version'),
      status: tourEnumByName(
        TourPackageStatus.values,
        json['status'],
        'status',
      ),
      createdAt: tourTimestamp(json, 'createdAt'),
      updatedAt: tourTimestamp(json, 'updatedAt'),
      publishedAt: json['publishedAt'] == null
          ? null
          : tourTimestamp(json, 'publishedAt'),
      contentProvenance: schemaVersion == 1 || json['contentProvenance'] == null
          ? TourContentProvenance.illustrativeDemo
          : tourEnumByName(
              TourContentProvenance.values,
              json['contentProvenance'],
              'contentProvenance',
            ),
      archiveStatus: json['archiveStatus'] == null
          ? TourArchiveStatus.active
          : tourEnumByName(
              TourArchiveStatus.values,
              json['archiveStatus'],
              'archiveStatus',
            ),
      whatsAppEnquiryContext: nullableTourString(
        json,
        'whatsAppEnquiryContext',
      ),
    );
    package.validate();
    return package;
  }
}
