import 'dart:math';

import '../../../core/models/geo_coordinates.dart';

enum JourneyEntryType { destinationVisit, activity }

class JourneyAccommodation {
  const JourneyAccommodation({
    required this.name,
    this.address = '',
    this.coordinates,
  });

  final String name;
  final String address;
  final GeoCoordinates? coordinates;

  void validate() {
    if (name.trim().isEmpty && address.trim().isEmpty) {
      throw const JourneyValidationException(
        'Enter an accommodation name or address.',
      );
    }
    if (coordinates != null && !coordinates!.isValid) {
      throw const JourneyValidationException(
        'Accommodation coordinates are outside valid bounds.',
      );
    }
  }

  Map<String, Object?> toJson() => {
    'name': name,
    'address': address,
    if (coordinates != null) 'coordinates': coordinates!.toJson(),
  };

  factory JourneyAccommodation.fromJson(Map<String, Object?> json) {
    final name = _requiredString(json, 'name');
    final address = _optionalString(json, 'address');
    final coordinates = json['coordinates'] == null
        ? null
        : GeoCoordinates.fromJson(json['coordinates']);
    final accommodation = JourneyAccommodation(
      name: name,
      address: address,
      coordinates: coordinates,
    );
    accommodation.validate();
    return accommodation;
  }
}

class JourneyEntry {
  const JourneyEntry({
    required this.id,
    required this.type,
    this.destinationId,
    this.title = '',
    this.notes = '',
    this.time,
  });

  final String id;
  final JourneyEntryType type;
  final String? destinationId;
  final String title;
  final String notes;
  final String? time;

  String get displayTitle => type == JourneyEntryType.activity
      ? title
      : (title.isNotEmpty ? title : '');

  void validate() {
    if (id.trim().isEmpty) {
      throw const JourneyValidationException('An itinerary entry needs an ID.');
    }
    if (type == JourneyEntryType.destinationVisit &&
        (destinationId == null || destinationId!.trim().isEmpty)) {
      throw const JourneyValidationException(
        'Choose a destination for this visit.',
      );
    }
    if (type == JourneyEntryType.activity && title.trim().isEmpty) {
      throw const JourneyValidationException('Enter an activity title.');
    }
    if (time != null && !_isValidTime(time!)) {
      throw const JourneyValidationException(
        'Use a valid 24-hour time, such as 09:30.',
      );
    }
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'type': type.name,
    if (destinationId != null) 'destinationId': destinationId,
    'title': title,
    'notes': notes,
    if (time != null) 'time': time,
  };

  factory JourneyEntry.fromJson(Map<String, Object?> json) {
    final typeName = _requiredString(json, 'type');
    final type = JourneyEntryType.values
        .where((value) => value.name == typeName)
        .firstOrNull;
    if (type == null) {
      throw FormatException('Unknown journey entry type: $typeName.');
    }
    final entry = JourneyEntry(
      id: _requiredString(json, 'id'),
      type: type,
      destinationId: _nullableString(json['destinationId']),
      title: _optionalString(json, 'title'),
      notes: _optionalString(json, 'notes'),
      time: _nullableString(json['time']),
    );
    entry.validate();
    return entry;
  }
}

class JourneyDay {
  JourneyDay({
    required this.dayNumber,
    List<JourneyEntry> entries = const [],
    this.accommodation,
  }) : entries = List.unmodifiable(entries);

  final int dayNumber;
  final List<JourneyEntry> entries;
  final JourneyAccommodation? accommodation;

  JourneyDay copyWith({
    int? dayNumber,
    List<JourneyEntry>? entries,
    JourneyAccommodation? accommodation,
    bool clearAccommodation = false,
  }) => JourneyDay(
    dayNumber: dayNumber ?? this.dayNumber,
    entries: entries ?? this.entries,
    accommodation: clearAccommodation
        ? null
        : accommodation ?? this.accommodation,
  );

  Map<String, Object?> toJson() => {
    'dayNumber': dayNumber,
    'entries': entries.map((entry) => entry.toJson()).toList(),
    if (accommodation != null) 'accommodation': accommodation!.toJson(),
  };

  factory JourneyDay.fromJson(Map<String, Object?> json) {
    final rawEntries = json['entries'];
    if (rawEntries is! List) {
      throw const FormatException('Journey day entries must be a list.');
    }
    final day = JourneyDay(
      dayNumber: _requiredInt(json, 'dayNumber'),
      entries: rawEntries
          .map((entry) => JourneyEntry.fromJson(_jsonObject(entry, 'entry')))
          .toList(),
      accommodation: json['accommodation'] == null
          ? null
          : JourneyAccommodation.fromJson(
              _jsonObject(json['accommodation'], 'accommodation'),
            ),
    );
    return day;
  }
}

class PersonalJourney {
  PersonalJourney({
    required this.id,
    required this.title,
    required this.startDate,
    required this.endDate,
    required List<JourneyDay> days,
    required this.createdAt,
    required this.updatedAt,
  }) : days = List.unmodifiable(days);

  static const maxDurationDays = 366;

  final String id;
  final String title;
  final DateTime startDate;
  final DateTime endDate;
  final List<JourneyDay> days;
  final DateTime createdAt;
  final DateTime updatedAt;

  int get durationDays => JourneyDates.inclusiveDays(startDate, endDate);

  DateTime dateForDay(int dayNumber) {
    if (dayNumber < 1 || dayNumber > durationDays) {
      throw RangeError.range(dayNumber, 1, durationDays, 'dayNumber');
    }
    return JourneyDates.addDays(startDate, dayNumber - 1);
  }

  void validate() {
    if (id.trim().isEmpty) {
      throw const JourneyValidationException('A journey needs an ID.');
    }
    if (title.trim().isEmpty || title.trim().length > 100) {
      throw const JourneyValidationException(
        'Journey title must be between 1 and 100 characters.',
      );
    }
    final start = JourneyDates.dateOnly(startDate);
    final end = JourneyDates.dateOnly(endDate);
    if (end.isBefore(start)) {
      throw const JourneyValidationException(
        'Journey end date must be on or after its start date.',
      );
    }
    final duration = JourneyDates.inclusiveDays(start, end);
    if (duration > maxDurationDays) {
      throw const JourneyValidationException(
        'A journey cannot be longer than 366 days.',
      );
    }
    if (days.length != duration) {
      throw const JourneyValidationException(
        'Journey must contain one itinerary day per calendar date.',
      );
    }
    final entryIds = <String>{};
    for (var index = 0; index < days.length; index++) {
      final day = days[index];
      if (day.dayNumber != index + 1) {
        throw const JourneyValidationException(
          'Itinerary days must be ordered and numbered consecutively.',
        );
      }
      day.accommodation?.validate();
      for (final entry in day.entries) {
        entry.validate();
        if (!entryIds.add(entry.id)) {
          throw JourneyValidationException(
            'Duplicate itinerary entry ID: ${entry.id}.',
          );
        }
      }
    }
  }

  PersonalJourney copyWith({
    String? title,
    DateTime? startDate,
    DateTime? endDate,
    List<JourneyDay>? days,
    DateTime? updatedAt,
  }) => PersonalJourney(
    id: id,
    title: title ?? this.title,
    startDate: startDate ?? this.startDate,
    endDate: endDate ?? this.endDate,
    days: days ?? this.days,
    createdAt: createdAt,
    updatedAt: updatedAt ?? DateTime.now().toUtc(),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'startDate': JourneyDates.toStorage(startDate),
    'endDate': JourneyDates.toStorage(endDate),
    'days': days.map((day) => day.toJson()).toList(),
    'createdAt': createdAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };

  factory PersonalJourney.fromJson(Map<String, Object?> json) {
    final rawDays = json['days'];
    if (rawDays is! List) {
      throw const FormatException('Journey days must be a list.');
    }
    final journey = PersonalJourney(
      id: _requiredString(json, 'id'),
      title: _requiredString(json, 'title'),
      startDate: JourneyDates.parseStorage(_requiredString(json, 'startDate')),
      endDate: JourneyDates.parseStorage(_requiredString(json, 'endDate')),
      days: rawDays
          .map((day) => JourneyDay.fromJson(_jsonObject(day, 'day')))
          .toList(),
      createdAt: _requiredDateTime(json, 'createdAt'),
      updatedAt: _requiredDateTime(json, 'updatedAt'),
    );
    journey.validate();
    return journey;
  }

  static PersonalJourney create({
    required String title,
    required DateTime startDate,
    required DateTime endDate,
    String? id,
    DateTime? now,
    List<JourneyDay>? days,
  }) {
    final start = JourneyDates.dateOnly(startDate);
    final end = JourneyDates.dateOnly(endDate);
    if (end.isBefore(start)) {
      throw const JourneyValidationException(
        'Journey end date must be on or after its start date.',
      );
    }
    final duration = JourneyDates.inclusiveDays(start, end);
    if (duration > maxDurationDays) {
      throw const JourneyValidationException(
        'A journey cannot be longer than 366 days.',
      );
    }
    final created = now ?? DateTime.now().toUtc();
    final journey = PersonalJourney(
      id: id ?? createJourneyId(),
      title: title.trim(),
      startDate: start,
      endDate: end,
      days:
          days ??
          List.generate(duration, (index) => JourneyDay(dayNumber: index + 1)),
      createdAt: created,
      updatedAt: created,
    );
    journey.validate();
    return journey;
  }
}

class JourneyDates {
  static DateTime dateOnly(DateTime date) =>
      DateTime.utc(date.year, date.month, date.day);

  static int inclusiveDays(DateTime startDate, DateTime endDate) =>
      dateOnly(endDate).difference(dateOnly(startDate)).inDays + 1;

  static DateTime addDays(DateTime date, int count) {
    final normalized = dateOnly(date);
    return DateTime.utc(
      normalized.year,
      normalized.month,
      normalized.day + count,
    );
  }

  static String toStorage(DateTime date) {
    final value = dateOnly(date);
    return '${value.year.toString().padLeft(4, '0')}-'
        '${value.month.toString().padLeft(2, '0')}-'
        '${value.day.toString().padLeft(2, '0')}';
  }

  static DateTime parseStorage(String value) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
    if (match == null) throw const FormatException('Invalid date-only value.');
    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);
    final parsed = DateTime.utc(year, month, day);
    if (parsed.year != year || parsed.month != month || parsed.day != day) {
      throw const FormatException(
        'Date-only value is not a real calendar date.',
      );
    }
    return parsed;
  }

  static String format(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final value = dateOnly(date);
    return '${months[value.month - 1]} ${value.day}, ${value.year}';
  }
}

List<JourneyDay> reconcileJourneyDays(
  List<JourneyDay> currentDays,
  int newDurationDays,
) {
  if (newDurationDays < 1 ||
      newDurationDays > PersonalJourney.maxDurationDays) {
    throw const JourneyValidationException(
      'Journey duration must be between 1 and 366 days.',
    );
  }
  return List.unmodifiable([
    for (var dayNumber = 1; dayNumber <= newDurationDays; dayNumber++)
      currentDays.where((day) => day.dayNumber == dayNumber).firstOrNull ??
          JourneyDay(dayNumber: dayNumber),
  ]);
}

List<JourneyDay> journeyDaysRemovedByRangeChange(
  List<JourneyDay> currentDays,
  int newDurationDays,
) => currentDays
    .where((day) => day.dayNumber > newDurationDays)
    .toList(growable: false);

class JourneyValidationException implements Exception {
  const JourneyValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

class JourneyStorageException implements Exception {
  const JourneyStorageException(this.message);

  final String message;

  @override
  String toString() => message;
}

class JourneyRecoveryAvailableException extends JourneyStorageException {
  JourneyRecoveryAvailableException({
    required this.recoveryJourneys,
    required String message,
  }) : super(message);

  final List<PersonalJourney> recoveryJourneys;
}

String createJourneyId() {
  final now = DateTime.now().toUtc().microsecondsSinceEpoch.toRadixString(36);
  final random = Random.secure().nextInt(0x7fffffff).toRadixString(36);
  return '$now-$random';
}

Map<String, Object?> _jsonObject(Object? value, String label) {
  if (value is Map<String, dynamic>) {
    return Map<String, Object?>.from(value);
  }
  throw FormatException('Journey $label must be an object.');
}

String _requiredString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('Journey field "$key" is missing or invalid.');
  }
  return value;
}

String _optionalString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) {
    return '';
  }
  if (value is! String) {
    throw FormatException('Journey field "$key" is invalid.');
  }
  return value;
}

String? _nullableString(Object? value) {
  if (value == null) {
    return null;
  }
  if (value is! String) {
    throw const FormatException('Optional text value is invalid.');
  }
  return value;
}

int _requiredInt(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! int) throw FormatException('Journey field "$key" is invalid.');
  return value;
}

DateTime _requiredDateTime(Map<String, Object?> json, String key) {
  final value = _requiredString(json, key);
  try {
    return DateTime.parse(value).toUtc();
  } on FormatException {
    throw FormatException('Journey field "$key" is not a valid timestamp.');
  }
}

bool _isValidTime(String value) {
  final match = RegExp(r'^(\d{2}):(\d{2})$').firstMatch(value);
  if (match == null) return false;
  final hour = int.parse(match.group(1)!);
  final minute = int.parse(match.group(2)!);
  return hour < 24 && minute < 60;
}
