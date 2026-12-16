import 'dart:async';

import 'package:ceylon_odyssey/features/enquiries/models/application_progress.dart';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'dart:convert';

import 'package:ceylon_odyssey/features/enquiries/viewmodels/enquiry_providers.dart';

import 'package:ceylon_odyssey/features/enquiries/data/enquiry_repository.dart';
import 'package:ceylon_odyssey/features/enquiries/models/enquiry.dart';
import 'package:ceylon_odyssey/features/official_tours/data/illustrative_tour_fixtures.dart';
import 'package:ceylon_odyssey/features/official_tours/models/tour_pricing.dart';
import 'package:ceylon_odyssey/features/profile/models/traveller_profile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Pending extends Fake implements EnquiryRepository<TourApplication> {
  final sent = Completer<void>();
  final response = Completer<Submission<TourApplication>>();
  @override
  Future<Submission<TourApplication>> submit(TourApplication request) {
    sent.complete();
    return response.future;
  }
}

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));
  const profile = TravellerProfile(
    fullName: 'Alice Example',
    email: 'alice@example.com',
    phoneNumber: '+14165550100',
    homeCountry: 'Canada',
    introduction: '',
  );
  final now = DateTime.utc(2030, 1, 1);
  final tour = IllustrativeTourFixtures.packages.first;
  final details = TravelDetails(
    id: 'A1234567890123456789',
    ownerUid: 'alice',
    contact: Contact.fromProfile(profile, '+1'),
    durationDays: tour.durationDays,
    adults: 2,
    children: 1,
    arrivalDate: DateTime.utc(2030, 1, 2),
    departureDate: DateTime.utc(2030, 1, 1 + tour.durationDays),
  );
  final draft = TourApplication.forPackage(details, tour, 'EUR');
  final custom = CustomTourRequest(
    details,
    flexibleDates: true,
    destinations: 'Kandy',
    activities: 'Hiking',
    interests: 'Nature',
    budgetCurrency: 'CAD',
    budgetMinor: 50001,
  );
  Json roundTrip(Json value) => jsonDecode(jsonEncode(value)) as Json;

  test(
    'draft and cloud schemas round trip without confusing status or timestamps',
    () {
      draft.validate(submittingAt: now);
      expect(draft.toJson().containsKey('status'), isFalse);
      expect(
        TourApplication.fromJson(roundTrip(draft.toJson())).toJson(),
        draft.toJson(),
      );
      expect(
        CustomTourRequest.fromJson(roundTrip(custom.toJson())).toJson(),
        custom.toJson(),
      );
      for (final status in EnquiryStatus.values) {
        final saved = Submission(draft, status, now, now);
        expect(
          Submission<TourApplication>.fromJson(
            roundTrip(saved.toJson()),
            TourApplication.fromJson,
          ).toJson(),
          saved.toJson(),
        );
      }
    },
  );
  test('contact, schema, count and date validation fail closed', () {
    for (final change in <Json>[
      {'contact': {}},
      {
        'contact': {...details.contact.toJson(), 'callingCode': '+94'},
      },
      {
        'contact': {...details.contact.toJson(), 'fullName': ' '},
      },
      {'ownerUid': ''},
      {'schemaVersion': 2},
      {'adults': 0},
      {'adults': 21},
      {'children': -1},
      {'children': 21},
      {'children': 0.5},
      {'arrivalDate': null},
      {'departureDate': now.toIso8601String()},
      {'durationDays': 0},
      {'packageTitle': ''},
    ]) {
      expect(
        () => TourApplication.fromJson({...draft.toJson(), ...change}),
        throwsFormatException,
      );
    }
    expect(
      () => draft.validate(submittingAt: details.arrivalDate),
      throwsFormatException,
    );
    expect(
      () => draft.validate(submittingAt: DateTime.utc(2031)),
      throwsFormatException,
    );
    // Past submissions remain readable.
    expect(
      TourApplication.fromJson(draft.toJson()).details.arrivalDate,
      details.arrivalDate,
    );
  });
  test('flexible holiday accepts open dates, budget requires integer and supported currency', () {
    final open = {
      ...custom.toJson(),
      'arrivalDate': null,
      'departureDate': null,
    };
    CustomTourRequest.fromJson(open).validate(submittingAt: now);
    for (final change in <Json>[
      {'flexibleDates': false},
      {'budgetMinor': 1.2},
      {'budgetMinor': 0},
      {'budgetMinor': null},
      {'budgetCurrency': 'ZZZ'},
      {'budgetCurrency': null},
    ]) {
      expect(
        () => CustomTourRequest.fromJson({...open, ...change}),
        throwsFormatException,
      );
    }
  });
  test('integer conversion rounds the original USD total once and rejects tampering', () {
    const estimate = Estimate(
      1001,
      TourPriceProvenance.illustrativeSample,
      'EUR',
      3,
    );
    expect(estimate.totalMinor, 2763);
    expect(estimate.totalUsdCents, 3003);
    expect(
      draft.pricingSnapshot!.provenance,
      TourPriceProvenance.illustrativeSample,
    );
    for (final change in <Json>[
      {'totalMinor': 1},
      {'unitMinor': 921.0},
      {'rateScaled': 1},
      {'scale': 1},
      {'rateSource': 'live'},
    ]) {
      expect(
        () => Estimate.fromJson({...estimate.toJson(), ...change}, 3),
        throwsFormatException,
      );
    }
  });
  test('manual lifecycle has terminal decisions and limited withdrawal', () {
    for (final state in EnquiryStatus.values) {
      expect(
        state.canWithdraw,
        [EnquiryStatus.submitted, EnquiryStatus.underReview].contains(state),
      );
      expect(
        EnquiryStatus.values.where(state.canReviewAs).toList(),
        switch (state) {
          EnquiryStatus.submitted => [EnquiryStatus.underReview],
          EnquiryStatus.underReview => [
            EnquiryStatus.approved,
            EnquiryStatus.rejected,
          ],
          _ => <EnquiryStatus>[],
        },
      );
    }
  });
  test('identical retries are safe and changed content conflicts', () {
    checkRetry(draft, TourApplication.fromJson(roundTrip(draft.toJson())));
    expect(
      () => checkRetry(draft, TourApplication.forPackage(details, tour, 'GBP')),
      throwsStateError,
    );
  });
  test('pending and failed submissions keep the draft and never signal confirmation', () async {
    SharedPreferences.setMockInitialValues({});
    final saved = LocalEnquiryDraft(
      applications,
      AccountScope('alice', () => 'alice'),
    );
    final repository = _Pending();
    var confirmed = false;
    final actions = EnquiryActions(repository, saved, () {
      confirmed = true;
    });
    final result = actions.submit(draft);
    await repository.sent.future;
    expect((await saved.load())!.details.id, details.id);
    expect(confirmed, isFalse);
    repository.response.completeError(StateError('offline'));
    await expectLater(result, throwsStateError);
    expect(confirmed, isFalse);
    expect((await saved.load())!.toJson(), draft.toJson());
  });
  test(
    'legacy drafts move to encrypted storage only after verification',
    () async {
      const key = 'enquiry.v1.local.tourApplications.YWxpY2U=';
      final raw = jsonEncode(draft.toJson());
      SharedPreferences.setMockInitialValues({
        key: raw,
        'displayCurrency': 'CAD',
      });
      final account = AccountScope('alice', () => 'alice');
      final target = LocalEnquiryDraft(
        applications,
        account,
        packageId: tour.id,
      );
      FlutterSecureStorage.setMockInitialValues({key: 'conflicting draft'});
      await expectLater(target.load(), throwsStateError);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(key), raw);
      FlutterSecureStorage.setMockInitialValues({});
      expect((await target.load())!.details.id, details.id);
      expect(prefs.getString(key), isNull);
      expect(prefs.getString('displayCurrency'), 'CAD');
      expect(await target.storage.read(key: '$key.${tour.id}'), raw);
      expect((await target.load())!.toJson(), draft.toJson());
    },
  );
  test('partial encrypted draft survives restart with project and package isolation', () async {
    SharedPreferences.setMockInitialValues({});
    final account = AccountScope('alice', () => 'alice');
    final target = LocalEnquiryDraft(applications, account, packageId: tour.id);
    final p = ApplicationProgress.start(
      tour,
      'alice',
      details.id,
      Uri.parse('/?adults=3&currency=EUR'),
    );
    p.notes = 'Vegetarian';
    p.children = 1;
    p.arrival = ApplicationProgress.earliest;
    await target.saveForm(p.toJson());
    expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
    final restored = LocalEnquiryDraft(
      applications,
      account,
      packageId: tour.id,
    );
    final copy = ApplicationProgress.restore(
      tour,
      (await restored.readForm())!,
    );
    expect(copy.toJson(), p.toJson());
    expect(copy.total, 4);
    expect(
      copy.departure!.difference(copy.arrival!).inDays,
      tour.durationDays - 1,
    );
    expect(copy.validDates, isTrue);
    copy.arrival = calendarDay(DateTime.now());
    expect(copy.validDates, isFalse);
    expect(
      await LocalEnquiryDraft(
        applications,
        account,
        packageId: 'other',
      ).readForm(),
      isNull,
    );
    expect(
      await LocalEnquiryDraft(
        applications,
        AccountScope('alice', () => 'alice', project: 'other'),
        packageId: tour.id,
      ).readForm(),
      isNull,
    );
    expect(
      await LocalEnquiryDraft(
        applications,
        AccountScope('bob', () => 'bob'),
        packageId: tour.id,
      ).readForm(),
      isNull,
    );
  });
  test('local drafts retain stable ids across offline retries and remain account scoped', () async {
    SharedPreferences.setMockInitialValues({});
    String? uid = 'alice';
    final alice = AccountScope('alice', () => uid);
    final saved = LocalEnquiryDraft(applications, alice);
    await saved.save(draft);
    await LocalEnquiryDraft(customRequests, alice).save(custom);
    uid = null;
    await expectLater(saved.load(), throwsStateError);
    uid = 'bob';
    final bob = LocalEnquiryDraft(applications, AccountScope('bob', () => uid));
    expect(await bob.load(), isNull);
    await expectLater(saved.clear(), throwsStateError);
    await expectLater(bob.save(draft), throwsStateError);
    uid = 'alice';
    expect((await saved.load())!.details.id, details.id);
    await saved.clear();
    expect(await saved.load(), isNull);
    expect(
      (await LocalEnquiryDraft(customRequests, alice).load())!.budgetMinor,
      50001,
    );
  });
}
