import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/firestore_database.dart';
import 'features/official_tours/data/firestore_tour_repository.dart';
import 'features/official_tours/viewmodels/tour_package_providers.dart';
import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'shared/widgets/app_state_views.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _initializeFirebaseAndRunApp();
}

Future<void> _initializeFirebaseAndRunApp() async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    final db = await openDatabase();
    runApp(
      ProviderScope(
        overrides: [
          firestoreProvider.overrideWithValue(db),
          tourPackageRepositoryProvider.overrideWithValue(
            FirestoreTourRepository.forDatabase(db),
          ),
        ],
        child: const CeylonOdysseyApp(),
      ),
    );
  } catch (error, stack) {
    assert(() {
      debugPrint(
        'Firebase initialization failed: ${error.runtimeType} ${error is FirebaseException ? error.code : ""}',
      );
      debugPrintStack(stackTrace: stack);
      return true;
    }());
    runApp(const _FirebaseInitializationFailureApp());
    return;
  }
}

class _FirebaseInitializationFailureApp extends StatelessWidget {
  const _FirebaseInitializationFailureApp();

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Ceylon Odyssey',
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: ThemeMode.system,
    home: Scaffold(
      body: SafeArea(
        child: AppErrorState(
          title: 'Ceylon Odyssey could not start',
          message: 'Firebase could not be initialized. Check the app configuration and connection, then try again.',
          onRetry: () => unawaited(_initializeFirebaseAndRunApp()),
        ),
      ),
    ),
  );
}
