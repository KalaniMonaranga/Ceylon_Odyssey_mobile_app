import 'package:ceylon_odyssey/features/enquiries/data/enquiry_repository.dart';
import 'package:ceylon_odyssey/features/enquiries/models/enquiry.dart';
import 'package:ceylon_odyssey/features/official_tours/data/illustrative_tour_fixtures.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

void verify(bool condition, String step) {
  if (!condition) throw StateError(step);
}

/// Standalone debug target. Only connects to the seeded loopback emulators.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  verify(
    kDebugMode && const bool.fromEnvironment('ODYSSEY_EMULATOR'),
    'emulator flag required',
  );
  try {
    final app = await Firebase.initializeApp(
      name: 'enquiry-smoke',
      demoProjectId: 'demo-odyssey',
    );
    verify(app.options.projectId == 'demo-odyssey', 'demo project required');
    final auth = FirebaseAuth.instanceFor(app: app);
    await auth.useAuthEmulator('127.0.0.1', 9099, automaticHostMapping: false);
    final db = FirebaseFirestore.instanceFor(app: app);
    db.settings = const Settings(persistenceEnabled: false);
    db.useFirestoreEmulator('127.0.0.1', 8181, automaticHostMapping: false);
    await auth.signOut();
    final uid = (await auth.createUserWithEmailAndPassword(
      email: 'smoke-${DateTime.now().microsecondsSinceEpoch}@example.invalid',
      password: db.collection('local').doc().id,
    )).user!.uid;
    final scope = AccountScope(
      uid,
      () => auth.currentUser?.uid,
      project: app.options.projectId,
    );
    final tours = FirestoreEnquiryRepository(db, applications, scope);
    final holidays = FirestoreEnquiryRepository(db, customRequests, scope);
    final tour = IllustrativeTourFixtures.packages.first;
    final start = calendarDay(DateTime.now().toUtc())
        .add(const Duration(days: 30));
    TravelDetails details(String id) => TravelDetails(
      id: id,
      ownerUid: uid,
      contact: const Contact(
        'Test Guest',
        'test@example.com',
        '+14165550100',
        '+1',
        'Canada',
      ),
      durationDays: tour.durationDays,
      adults: 2,
      children: 1,
      arrivalDate: start,
      departureDate: start.add(Duration(days: tour.durationDays - 1)),
    );
    final application = TourApplication.forPackage(
      details(tours.newId()),
      tour,
      'EUR',
    );
    final custom = CustomTourRequest(
      details(holidays.newId()),
      flexibleDates: true,
    );
    final first = await tours.submit(application);
    verify(first.status == EnquiryStatus.submitted, 'submit');
    final retry = await tours.submit(application);
    verify(
      retry.createdAt == first.createdAt && (await tours.mine()).length == 1,
      'retry',
    );
    verify(
      (await tours.withdraw(application.details.id)).status ==
          EnquiryStatus.withdrawn,
      'withdraw',
    );
    await holidays.submit(custom);
    verify(
      (await holidays.mine()).single.request.details.id == custom.details.id,
      'list',
    );
    await auth.signOut();
    var denied = false;
    try {
      await holidays.mine();
    } on StateError {
      denied = true;
    }
    verify(denied, 'sign out');
    debugPrint('E1_SMOKE PASS');
  } catch (error, stack) {
    debugPrint(
      'E1_SMOKE FAIL ${error is FirebaseException ? error.code : error.runtimeType} ${stack.toString().split('\n').take(4).join(" ")}',
    );
  }
}
