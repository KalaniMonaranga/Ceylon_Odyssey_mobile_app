import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final firestoreProvider = Provider<FirebaseFirestore>(
  (ref) => FirebaseFirestore.instance,
);

Future<FirebaseFirestore> openDatabase() async {
  const local = kDebugMode && bool.fromEnvironment('ODYSSEY_EMULATOR');
  final app = local
      ? await Firebase.initializeApp(
          name: 'odyssey-emulators',
          demoProjectId: 'demo-odyssey',
        )
      : Firebase.app();
  final db = FirebaseFirestore.instanceFor(app: app, databaseId: '(default)');
  db.settings = const Settings(persistenceEnabled: true);
  if (local) {
    await FirebaseAuth.instanceFor(app: app)
        .useAuthEmulator('127.0.0.1', 9099, automaticHostMapping: false);
    db.useFirestoreEmulator('127.0.0.1', 8181, automaticHostMapping: false);
  }
  return db;
}
