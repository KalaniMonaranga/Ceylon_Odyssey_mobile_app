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
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('guest continues into tailor-made enquiry and account history', (
    tester,
  ) async {
    final requirements =
        'Emulator tailor-made history ${DateTime.now().microsecondsSinceEpoch}';
    if (!kDebugMode ||
        !_emulatorMode ||
        !_testEmail.endsWith('@example.invalid')) {
      throw StateError(
        'This test requires a synthetic customer and local Firebase emulators.',
      );
    }

    await app.main();
    final emulatorApp = Firebase.app('odyssey-emulators');
    if (emulatorApp.options.projectId != 'demo-odyssey') {
      throw StateError('The application must use the demo Firebase project.');
    }
    final auth = FirebaseAuth.instanceFor(app: emulatorApp);
    final db = FirebaseFirestore.instanceFor(app: emulatorApp);
    await auth.signOut();
    await tester.pumpAndSettle();
    await binding.convertFlutterSurfaceToImage();

    await _tapText(tester, 'Tailor-made holidays');
    expect(
      find.textContaining('Sign in to save a private draft'),
      findsOneWidget,
    );
    await _capture(binding, 'tailor-made-guest');
    await _tapText(tester, 'Sign in');
    expect(find.text('Welcome back'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(0), _testEmail);
    await tester.enterText(find.byType(TextFormField).at(1), _testPassword);
    await _tapText(tester, 'Login');
    await tester.pumpAndSettle();
    expect(find.text('Step 1 of 3 · Travel and preferences'), findsOneWidget);

    await tester.enterText(_field('Preferred destinations'), 'Kandy');
    await tester.enterText(_field('Interests and travel style'), 'Culture');
    await tester.enterText(
      _field('Special requirements (optional)'),
      requirements,
    );
    await _tapText(tester, 'Continue to contact');
    expect(find.text('Step 2 of 3 · Contact'), findsOneWidget);
    await tester.enterText(_field('Full name'), 'Sample Travel Customer');
    await tester.enterText(_field('Email address'), _testEmail);
    await _chooseCountry(tester, 'Country of residence', 'Canada');
    await _chooseCountry(tester, 'International calling code', 'Canada');
    await tester.enterText(_field('Phone number'), '4165550100');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await _capture(binding, 'tailor-made-contact');

    await _tapText(tester, 'Review request');
    expect(find.text('Review your request'), findsOneWidget);
    expect(find.text('Sample Travel Customer'), findsOneWidget);
    expect(find.textContaining(requirements), findsOneWidget);
    await _capture(binding, 'tailor-made-review');
    await _tapText(
      tester,
      'I agree to send these contact details and holiday preferences for review.',
    );
    await _tapText(tester, 'Submit enquiry');
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Holiday enquiry submitted'), findsOneWidget);
    await _capture(binding, 'tailor-made-confirmation');

    final account = auth.currentUser!;
    final submissions = await db
        .collection('customTourRequests')
        .where('ownerUid', isEqualTo: account.uid)
        .get(const GetOptions(source: Source.server));
    final matching = submissions.docs
        .where((doc) => doc.data()['specialRequirements'] == requirements)
        .toList();
    expect(matching, hasLength(1));
    final record = matching.single;
    expect(record.data()['status'], 'submitted');
    expect(record.data()['destinations'], 'Kandy');

    await _tapText(tester, 'View my enquiries');
    expect(find.text('My enquiries'), findsOneWidget);
    expect(find.text('Kandy'), findsWidgets);
    await _capture(binding, 'customer-enquiry-history');
    await tester.tap(find.text('Kandy').last);
    await tester.pumpAndSettle();
    await _tapText(tester, 'Withdraw enquiry');
    expect(find.text('Withdraw this enquiry?'), findsOneWidget);
    await _tapText(tester, 'Withdraw');
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    final withdrawn = await db
        .collection('customTourRequests')
        .doc(record.id)
        .get(const GetOptions(source: Source.server));
    expect(withdrawn.data()?['status'], 'withdrawn');
    expect(tester.takeException(), isNull);
  });
}

Finder _field(String label) => find.widgetWithText(TextFormField, label);

Future<void> _chooseCountry(
  WidgetTester tester,
  String field,
  String country,
) async {
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
  await tester.ensureVisible(_field(field));
  await tester.tap(_field(field));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).last, country);
  await tester.pumpAndSettle();
  await tester.tap(find.text(country).last);
  await tester.pumpAndSettle();
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
}

Future<void> _tapText(WidgetTester tester, String value) async {
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
  final candidates = find.text(value);
  if (candidates.evaluate().isEmpty) {
    final listViews = find.byType(ListView);
    final scrollable = listViews.evaluate().isNotEmpty
        ? find
              .descendant(of: listViews.last, matching: find.byType(Scrollable))
              .first
        : find.byType(Scrollable).last;
    await tester.scrollUntilVisible(candidates, 400, scrollable: scrollable);
  }
  final target = candidates.last;
  final scrollables = find.ancestor(
    of: target,
    matching: find.byType(Scrollable),
  );
  final viewportHeight =
      tester.view.physicalSize.height / tester.view.devicePixelRatio;
  for (var attempt = 0; attempt < 8; attempt++) {
    final rect = tester.getRect(target);
    if (rect.top >= 0 && rect.bottom <= viewportHeight) break;
    if (scrollables.evaluate().isEmpty) break;
    await tester.drag(scrollables.first, Offset(0, rect.top < 0 ? 400 : -400));
    await tester.pumpAndSettle();
  }
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _capture(
  IntegrationTestWidgetsFlutterBinding binding,
  String name,
) async {
  expect(await binding.takeScreenshot(name), isNotEmpty);
}
