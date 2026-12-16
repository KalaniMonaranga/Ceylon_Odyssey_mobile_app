import 'package:ceylon_odyssey/main.dart' as app;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

const _emulatorMode = bool.fromEnvironment('ODYSSEY_EMULATOR');
const _testPassword = 'DemoOnly-StageE2-Password!';
const _testEmail = String.fromEnvironment('STAGE_E2_TEST_EMAIL');
const _tourTitle = 'Buddhist Heritage Pilgrimage';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('guest to server-confirmed tour application', (tester) async {
    if (!kDebugMode || !_emulatorMode) {
      throw StateError('This test must use Firebase emulators in debug mode.');
    }
    if (!_testEmail.endsWith('@example.invalid')) {
      throw StateError('A synthetic Auth-emulator identity is required.');
    }

    await app.main();
    final emulatorApp = Firebase.app('odyssey-emulators');
    if (emulatorApp.options.projectId != 'demo-odyssey') {
      throw StateError('The application must use the demo Firebase project.');
    }
    final emulatorDb = FirebaseFirestore.instanceFor(app: emulatorApp);
    await FirebaseAuth.instanceFor(app: emulatorApp).signOut();
    await tester.pumpAndSettle();
    await binding.convertFlutterSurfaceToImage();

    await tester.tap(find.text('Tours').last);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text(_tourTitle), findsOneWidget);
    await tester.tap(find.text(_tourTitle));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Day-by-day itinerary'),
      400,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Day-by-day itinerary'), findsOneWidget);
    final apply = find.text('Apply for this tour');
    await tester.ensureVisible(apply);
    await _capture(binding, tester, '01-tour-details');

    final currencyButton = find.textContaining(' ▾');
    expect(currencyButton, findsOneWidget);
    await tester.tap(currencyButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('EUR').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(apply);
    await tester.tap(apply);
    await tester.pumpAndSettle();
    expect(find.text('Sign in to apply'), findsOneWidget);
    await _capture(binding, tester, '02-guest-application');

    await tester.tap(find.text('Sign in to apply'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    await _capture(binding, tester, '03-sign-in');
    await tester.enterText(find.byType(TextFormField).at(0), _testEmail);
    await tester.enterText(find.byType(TextFormField).at(1), _testPassword);
    await _tapText(tester, 'Login');
    expect(find.textContaining('Step 1 of 3'), findsOneWidget);
    expect(find.text(_tourTitle), findsOneWidget);
    expect(find.text('EUR'), findsOneWidget);

    await tester.ensureVisible(find.byTooltip('Add Children'));
    await tester.tap(find.byTooltip('Add Children'));
    await _tapText(tester, 'Choose arrival date');
    await _tapText(tester, 'OK');
    expect(find.textContaining('Departure ·'), findsOneWidget);
    expect(find.text('Total travellers · 2'), findsOneWidget);
    expect(find.textContaining('per person × 2'), findsOneWidget);
    expect(find.textContaining('estimated total'), findsOneWidget);
    expect(find.textContaining('Arrival ·'), findsOneWidget);
    await _capture(binding, tester, '04-travel-details');

    await tester.enterText(
      find.byType(TextFormField).first,
      'Vegetarian meals',
    );
    await _tapText(tester, 'Continue to contact');
    expect(find.textContaining('Step 2 of 3'), findsOneWidget);

    await tester.enterText(_field('Full name'), 'Emulator Applicant');
    await tester.enterText(_field('Email address'), _testEmail);
    await _chooseCountry(tester, 'Country of residence', 'Canada');
    await _chooseCountry(tester, 'Calling code', 'Canada');
    await tester.ensureVisible(_field('Phone number'));
    await tester.enterText(_field('Phone number'), '4165550100');
    await tester.pumpAndSettle();
    expect(find.text('Draft saved on this device'), findsOneWidget);
    await _capture(binding, tester, '05-customer-information');
    await emulatorDb.disableNetwork();
    expect(find.text('Application submitted'), findsNothing);
    await _capture(binding, tester, '05-offline-draft');
    await emulatorDb.enableNetwork();

    await _tapText(tester, 'Review application');
    expect(find.text('Review your enquiry'), findsOneWidget);
    expect(find.text('Emulator Applicant'), findsOneWidget);
    expect(find.textContaining('Vegetarian meals'), findsOneWidget);
    await _tapText(tester, 'Edit contact details');
    await tester.enterText(_field('Full name'), 'Emulator Applicant Edited');
    await _tapText(tester, 'Review application');
    expect(find.text('Emulator Applicant Edited'), findsOneWidget);
    expect(find.textContaining('EUR 2,373.60 estimated total'), findsOneWidget);
    await _capture(binding, tester, '06-review');

    await tester.ensureVisible(
      find.text('I agree to send these details to Ceylon Odyssey for review.'),
    );
    await tester.tap(
      find.text('I agree to send these details to Ceylon Odyssey for review.'),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
      isTrue,
    );
    final submitButton = find.ancestor(
      of: find.text('Submit application'),
      matching: find.byType(FilledButton),
    );
    expect(tester.widget<FilledButton>(submitButton).onPressed, isNotNull);
    await tester.ensureVisible(find.text('Submit application'));
    await tester.tap(find.text('Submit application'));
    await tester.pump();
    expect(find.text('Submitting…'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await _capture(binding, tester, '07-confirmation');
    expect(find.text('Application submitted'), findsOneWidget);
    expect(find.text('Test submission · Firebase emulators'), findsOneWidget);
    expect(find.text('Submitted'), findsOneWidget);
    expect(find.text('Reference number'), findsOneWidget);
    final auth = FirebaseAuth.instanceFor(app: emulatorApp);
    final user = auth.currentUser;
    expect(user, isNotNull);
    final submitted = await emulatorDb
        .collection('tourApplications')
        .where('ownerUid', isEqualTo: user!.uid)
        .get(const GetOptions(source: Source.server));
    expect(submitted.docs, hasLength(1));
    expect(submitted.docs.single.data()['status'], 'submitted');
    expect(tester.takeException(), isNull);
  });
}

Finder _field(String label) => find.widgetWithText(TextFormField, label);

Future<void> _chooseCountry(
  WidgetTester tester,
  String field,
  String country,
) async {
  await tester.ensureVisible(_field(field));
  await tester.tap(_field(field));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).last, country);
  await tester.pumpAndSettle();
  await tester.tap(find.text(country).last);
  await tester.pumpAndSettle();
}

Future<void> _tapText(WidgetTester tester, String value) async {
  final target = find.text(value);
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _capture(
  IntegrationTestWidgetsFlutterBinding binding,
  WidgetTester tester,
  String name,
) async {
  await tester.pumpAndSettle();
  expect(await binding.takeScreenshot(name), isNotEmpty);
}
