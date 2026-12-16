import 'dart:async';

import 'package:ceylon_odyssey/features/authentication/models/auth_account.dart';
import 'package:ceylon_odyssey/features/authentication/viewmodels/auth_providers.dart';
import 'package:ceylon_odyssey/features/enquiries/data/enquiry_repository.dart';
import 'package:ceylon_odyssey/features/enquiries/models/application_progress.dart';
import 'package:ceylon_odyssey/features/enquiries/models/enquiry.dart';
import 'package:ceylon_odyssey/features/enquiries/viewmodels/enquiry_providers.dart';
import 'package:ceylon_odyssey/features/enquiries/views/tour_application_screen.dart';
import 'package:ceylon_odyssey/features/official_tours/data/illustrative_tour_fixtures.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Repository extends Fake implements EnquiryRepository<TourApplication> {
  final attempts = <TourApplication>[];
  late final pending = Completer<Submission<TourApplication>>();
  @override
  String newId() => 'A1234567890123456789';
  @override
  Future<Submission<TourApplication>> submit(TourApplication request) async {
    attempts.add(request);
    if (attempts.length == 1) {
      throw FirebaseException(plugin: 'cloud_firestore', code: 'unavailable');
    }
    return pending.future;
  }
}

void main() {
  final tour = IllustrativeTourFixtures.packages.first;
  const account = AuthAccount(
    uid: 'alice',
    email: 'alice@example.com',
    displayName: 'Alice Example',
    emailVerified: true,
    role: AuthRole.customer,
  );
  late _Repository repo;
  late LocalEnquiryDraft<TourApplication> store;
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    repo = _Repository();
    store = LocalEnquiryDraft(
      applications,
      AccountScope('alice', () => 'alice'),
      packageId: tour.id,
    );
  });
  Future<void> mount(
    WidgetTester tester, {
    bool guest = false,
    bool dark = false,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authSessionProvider.overrideWith(
            (ref) => Stream.value(guest ? null : account),
          ),
          packageActionsProvider(tour.id)
              .overrideWith((ref) => EnquiryActions(repo, store, () {})),
        ],
        child: MaterialApp(
          theme: dark ? ThemeData.dark() : ThemeData.light(),
          home: TourApplicationScreen(
            packageId: tour.id,
            location: Uri.parse('/tours/${tour.id}/apply?adults=2'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    final target = find.text(text);
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'guest can identify the selected tour without accessing personal fields',
    (tester) async {
      await mount(tester, guest: true);
      expect(find.text(tour.title), findsOneWidget);
      expect(find.text('Sign in to apply'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
    },
  );
  testWidgets('future arrival required and contact errors are accessible', (
    tester,
  ) async {
    await mount(tester);
    await tap(tester, 'Continue to contact');
    expect(find.textContaining('Choose a future'), findsOneWidget);
    await tap(tester, 'Choose arrival date');
    await tap(tester, 'OK');
    await tap(tester, 'Continue to contact');
    await tap(tester, 'Review application');
    expect(find.textContaining('Enter your full name'), findsOneWidget);
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(find.textContaining('Check your number'), findsOneWidget);
    expect(repo.attempts, isEmpty);
  });
  testWidgets(
    'review edits, explicit retry, double tap and server receipt in dark mode',
    (tester) async {
      final p = ApplicationProgress(tour, account.uid, repo.newId())
        ..arrival = ApplicationProgress.earliest
        ..adults = 2
        ..children = 1
        ..country = 'Canada'
        ..name = account.displayName
        ..email = account.email
        ..code = '+1'
        ..phone = '4165550100';
      await store.saveForm(p.toJson());
      await mount(tester, dark: true);
      expect(find.text('Draft restored on this device'), findsOneWidget);
      expect(find.textContaining('per person × 3'), findsOneWidget);
      await tap(tester, 'Continue to contact');
      await tap(tester, 'Review application');
      await tap(tester, 'Edit contact details');
      expect(find.text('4165550100'), findsOneWidget);
      await tap(tester, 'Review application');
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Submit application'),
            )
            .onPressed,
        isNull,
      );
      const consent =
          'I agree to send these details to Ceylon Odyssey for review.';
      await tap(tester, consent);
      await tap(tester, 'Submit application');
      expect(find.textContaining('Submission not confirmed'), findsOneWidget);
      expect((await store.load())!.details.id, p.id);
      expect(repo.attempts.length, 1);
      await tap(tester, consent);
      final button = find.text('Retry submission');
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.tap(button);
      await tester.pump();
      expect(repo.attempts.map((a) => a.details.id), [p.id, p.id]);
      expect(find.text('Application submitted'), findsNothing);
      final now = DateTime.now().toUtc();
      repo.pending.complete(
        Submission(repo.attempts.last, EnquiryStatus.submitted, now, now),
      );
      await tester.pumpAndSettle();
      expect(find.text('Application submitted'), findsOneWidget);
      expect(find.text(p.id), findsOneWidget);
      expect(await store.readForm(), isNull);
    },
  );
}
