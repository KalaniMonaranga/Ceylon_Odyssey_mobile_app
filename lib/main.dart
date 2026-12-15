import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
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
  } catch (_) {
    runApp(const _FirebaseInitializationFailureApp());
    return;
  }

  runApp(const ProviderScope(child: CeylonOdysseyApp()));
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
