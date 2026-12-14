import 'package:ceylon_odyssey/core/models/geo_coordinates.dart';
import 'package:ceylon_odyssey/features/my_trips/models/personal_journey.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('date math is inclusive across leap years and year boundaries', () {
    final leapStart = DateTime.utc(2024, 2, 28);
    final leapEnd = DateTime.utc(2024, 3, 1);
    expect(JourneyDates.inclusiveDays(leapStart, leapEnd), 3);
    expect(
      JourneyDates.toStorage(JourneyDates.addDays(leapStart, 1)),
      '2024-02-29',
    );

    final yearStart = DateTime.utc(2025, 12, 31);
    final yearEnd = DateTime.utc(2026, 1, 2);
    expect(JourneyDates.inclusiveDays(yearStart, yearEnd), 3);
    expect(
      JourneyDates.toStorage(JourneyDates.addDays(yearStart, 1)),
      '2026-01-01',
    );
    expect(JourneyDates.inclusiveDays(leapStart, leapStart), 1);
  });

  test('date-only parsing rejects impossible calendar dates', () {
    expect(
      () => JourneyDates.parseStorage('2025-02-29'),
      throwsFormatException,
    );
    expect(JourneyDates.parseStorage('2024-02-29'), DateTime.utc(2024, 2, 29));
  });

  test(
    'journey JSON round-trips ordered entries and optional accommodation',
    () {
      final journey = _journey(
        days: [
          JourneyDay(
            dayNumber: 1,
            entries: const [
              JourneyEntry(
                id: 'visit-ella',
                type: JourneyEntryType.destinationVisit,
                destinationId: 'ella',
              ),
              JourneyEntry(
                id: 'activity-train',
                type: JourneyEntryType.activity,
                title: 'Scenic train ride',
                notes: 'Reserve time for the viewpoint.',
                time: '09:30',
              ),
            ],
            accommodation: const JourneyAccommodation(
              name: 'Hill country stay',
              address: 'Ella town',
              coordinates: GeoCoordinates(latitude: 6.8667, longitude: 81.0466),
            ),
          ),
          JourneyDay(dayNumber: 2),
        ],
      );

      final restored = PersonalJourney.fromJson(journey.toJson());
      expect(restored.id, journey.id);
      expect(restored.durationDays, 2);
      expect(restored.days.first.entries.map((entry) => entry.id), [
        'visit-ella',
        'activity-train',
      ]);
      expect(restored.days.first.accommodation?.name, 'Hill country stay');
      expect(restored.days.first.accommodation?.coordinates?.latitude, 6.8667);
    },
  );

  test('journey validates end date and maximum inclusive duration', () {
    expect(
      () => PersonalJourney.create(
        id: 'bad-range',
        title: 'Backwards',
        startDate: DateTime.utc(2026, 5, 2),
        endDate: DateTime.utc(2026, 5, 1),
      ),
      throwsA(isA<JourneyValidationException>()),
    );
    expect(
      () => PersonalJourney.create(
        id: 'too-long',
        title: 'Too long',
        startDate: DateTime.utc(2025, 1, 1),
        endDate: DateTime.utc(2026, 1, 2),
      ),
      throwsA(isA<JourneyValidationException>()),
    );
  });

  test(
    'date range changes preserve days by sequence and report planned days',
    () {
      final days = [
        JourneyDay(
          dayNumber: 1,
          entries: const [
            JourneyEntry(
              id: 'visit-1',
              type: JourneyEntryType.destinationVisit,
              destinationId: 'ella',
            ),
          ],
        ),
        JourneyDay(
          dayNumber: 2,
          entries: const [
            JourneyEntry(
              id: 'activity-2',
              type: JourneyEntryType.activity,
              title: 'Walk',
            ),
          ],
        ),
        JourneyDay(dayNumber: 3),
      ];

      final extended = reconcileJourneyDays(days, 5);
      expect(extended.map((day) => day.dayNumber), [1, 2, 3, 4, 5]);
      expect(extended[1].entries.single.id, 'activity-2');
      expect(extended[4].entries, isEmpty);
      expect(journeyDaysRemovedByRangeChange(extended, 1).length, 4);
    },
  );

  test('entry and accommodation validation rejects invalid data', () {
    expect(
      () => const JourneyEntry(
        id: 'bad-time',
        type: JourneyEntryType.activity,
        title: 'Walk',
        time: '25:90',
      ).validate(),
      throwsA(isA<JourneyValidationException>()),
    );
    expect(
      () => const JourneyAccommodation(
        name: 'Stay',
        coordinates: GeoCoordinates(latitude: 95, longitude: 0),
      ).validate(),
      throwsA(isA<JourneyValidationException>()),
    );
  });
}

PersonalJourney _journey({List<JourneyDay>? days}) => PersonalJourney.create(
  id: 'journey-1',
  title: 'Central highlands',
  startDate: DateTime.utc(2024, 2, 28),
  endDate: DateTime.utc(2024, 2, 29),
  days: days,
  now: DateTime.utc(2024, 1, 1),
);
