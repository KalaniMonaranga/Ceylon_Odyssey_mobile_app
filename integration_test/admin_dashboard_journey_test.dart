import 'package:ceylon_odyssey/main.dart' as app;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

const _emulatorMode = bool.fromEnvironment('ODYSSEY_EMULATOR');
const _adminEmail = String.fromEnvironment('STAGE_E2_ADMIN_EMAIL');
const _adminPassword = String.fromEnvironment('STAGE_E2_ADMIN_PASSWORD');
const _sampleRequestId = 'AdminRequest00000001';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('admin package and enquiry management journey', (tester) async {
    final createdTitle =
        'Emulator Admin Test Tour ${DateTime.now().microsecondsSinceEpoch}';
    final editedTitle = '$createdTitle Edited';
    if (!kDebugMode ||
        !_emulatorMode ||
        !_adminEmail.endsWith('@example.invalid') ||
        _adminPassword.isEmpty) {
      throw StateError(
        'This test requires a synthetic admin account and local Firebase emulators.',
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
    await auth.signInWithEmailAndPassword(
      email: _adminEmail,
      password: _adminPassword,
    );
    await auth.currentUser!.getIdToken(true);
    await tester.pumpAndSettle();
    await binding.convertFlutterSurfaceToImage();

    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    await _tapText(tester, 'Administration');
    await tester.pumpAndSettle();
    expect(find.text('Administration'), findsOneWidget);
    expect(find.text('Create package'), findsOneWidget);
    await _capture(binding, 'admin-dashboard');

    await _tapText(tester, 'Create package');
    await tester.pumpAndSettle();
    expect(find.text('Create tour package'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Package title'),
      createdTitle,
    );
    await tester.tap(find.text('draft').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('published').last);
    await tester.pumpAndSettle();
    await _tapText(tester, 'Save package');
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await _ensurePackageVisible(tester, createdTitle);
    expect(_packageTitle(createdTitle), findsOneWidget);

    final created = await db
        .collection('tourPackages')
        .where('title', isEqualTo: createdTitle)
        .get(const GetOptions(source: Source.server));
    expect(created.docs, hasLength(1));
    final packageId = created.docs.single.id;
    expect(created.docs.single.data()['status'], 'published');

    await _ensurePackageVisible(tester, createdTitle);
    await tester.tap(_packageTitle(createdTitle).last);
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Package title'),
      editedTitle,
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await _tapText(tester, 'Save package');
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await _ensurePackageVisible(tester, editedTitle);
    expect(_packageTitle(editedTitle), findsOneWidget);

    final packageCard = find.ancestor(
      of: _packageTitle(editedTitle),
      matching: find.byType(Card),
    );
    await tester.tap(
      find.descendant(
        of: packageCard.first,
        matching: find.byTooltip('Package actions'),
      ),
    );
    await tester.pumpAndSettle();
    await _tapText(tester, 'Archive package');
    await tester.pumpAndSettle();
    await _tapText(tester, 'Archive');
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: packageCard.first,
        matching: find.textContaining('archived'),
      ),
      findsOneWidget,
    );
    final archived = await db
        .collection('tourPackages')
        .doc(packageId)
        .get(const GetOptions(source: Source.server));
    expect(archived.data()?['status'], 'unpublished');
    expect(archived.data()?['archiveStatus'], 'archived');
    await _capture(binding, 'admin-package-archived');

    await tester.tap(find.text('Tailor-made').last);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Kandy'), findsOneWidget);
    await tester.tap(find.text('Kandy').last);
    await tester.pumpAndSettle();
    expect(find.text('Sample Enquiry Customer'), findsOneWidget);
    await _capture(binding, 'admin-enquiry-review');
    await _tapText(tester, 'Mark under review');
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    var request = await db
        .collection('customTourRequests')
        .doc(_sampleRequestId)
        .get(const GetOptions(source: Source.server));
    expect(request.data()?['status'], 'underReview');

    await tester.tap(find.text('Kandy').last);
    await tester.pumpAndSettle();
    await _tapText(tester, 'Approve enquiry');
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    request = await db
        .collection('customTourRequests')
        .doc(_sampleRequestId)
        .get(const GetOptions(source: Source.server));
    expect(request.data()?['status'], 'approved');
    await _capture(binding, 'admin-enquiry-approved');
    expect(tester.takeException(), isNull);
  });
}

Future<void> _tapText(WidgetTester tester, String value) async {
  await _ensureTextVisible(tester, value);
  await tester.tap(find.text(value).last);
  await tester.pumpAndSettle();
}

Future<void> _ensureTextVisible(WidgetTester tester, String value) async {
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
}

Finder _packageTitle(String title) =>
    find.descendant(of: find.byType(ListTile), matching: find.text(title));

Future<void> _ensurePackageVisible(WidgetTester tester, String title) async {
  final candidates = _packageTitle(title);
  final listViews = find.byType(ListView);
  final scrollable = find
      .descendant(of: listViews.last, matching: find.byType(Scrollable))
      .first;
  final viewportHeight =
      tester.view.physicalSize.height / tester.view.devicePixelRatio;
  for (var attempt = 0; attempt < 12; attempt++) {
    if (candidates.evaluate().isNotEmpty) {
      final rect = tester.getRect(candidates.last);
      if (rect.top >= 0 && rect.bottom <= viewportHeight) return;
    }
    await tester.drag(scrollable, const Offset(0, -400));
    await tester.pumpAndSettle();
  }
  await tester.ensureVisible(candidates.last);
}

Future<void> _capture(
  IntegrationTestWidgetsFlutterBinding binding,
  String name,
) async {
  expect(await binding.takeScreenshot(name), isNotEmpty);
}
