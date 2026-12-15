import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firestore_database.dart';
import '../models/traveller_profile.dart';

abstract interface class CloudProfileRepository {
  Future<Map<String, Object?>?> read(String uid);
  Future<void> upload(
    String uid,
    TravellerProfile profile,
    String currency, {
    required bool consent,
  });
}

// Intentionally dormant. The device profile editor does not call this API.
final cloudProfileRepositoryProvider = Provider<CloudProfileRepository>((ref) {
  final db = ref.watch(firestoreProvider);
  return FirestoreProfileRepository(
    db,
    () => FirebaseAuth.instanceFor(app: db.app).currentUser?.uid,
  );
});

class FirestoreProfileRepository implements CloudProfileRepository {
  FirestoreProfileRepository(this.db, this.currentUid);
  final FirebaseFirestore db;
  final String? Function() currentUid;

  void _check(String uid) {
    if (uid.isEmpty || uid != currentUid()) {
      throw StateError('Sign in to the profile owner account.');
    }
  }

  @override
  Future<Map<String, Object?>?> read(String uid) async {
    _check(uid);
    final snapshot = await db
        .collection('users')
        .doc(uid)
        .get(const GetOptions(source: Source.server));
    _check(uid);
    return snapshot.data();
  }

  @override
  Future<void> upload(
    String uid,
    TravellerProfile profile,
    String currency, {
    required bool consent,
  }) async {
    _check(uid);
    if (!consent) {
      throw StateError('Cloud profile consent required.');
    }
    final ref = db.collection('users').doc(uid);
    await db.runTransaction((tx) async {
      _check(uid);
      final current = await tx.get(ref);
      _check(uid);
      final data = <String, dynamic>{
        'email': profile.emailAddress,
        'fullName': profile.fullName.trim(),
        'countryOfResidence': profile.homeCountry,
        'nationality': profile.nationality,
        'phoneNumber': profile.phoneNumber.replaceAll(RegExp(r'[ ()-]'), ''),
        'preferredLanguage': profile.language,
        'preferredCurrency': currency,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (current.exists) {
        tx.update(ref, data);
      } else {
        tx.set(ref, {...data, 'createdAt': FieldValue.serverTimestamp()});
      }
    });
  }
}
