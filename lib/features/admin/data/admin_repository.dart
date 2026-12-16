import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../enquiries/data/enquiry_repository.dart' as enquiry;
import '../../enquiries/models/enquiry.dart';
import '../../official_tours/data/firestore_tour_repository.dart';
import '../../official_tours/models/tour_package.dart';

class AdminRepository {
  AdminRepository(this.db);

  final FirebaseFirestore db;
  static const _server = GetOptions(source: Source.server);

  CollectionReference<Map<String, dynamic>> get _packages =>
      db.collection('tourPackages');

  String newPackageId() => _packages.doc().id;

  Future<List<TourPackage>> packages() async {
    final snapshot = await _packages.get(_server);
    if (snapshot.metadata.isFromCache || snapshot.metadata.hasPendingWrites) {
      throw StateError('Server-confirmed package data is required.');
    }
    return List.unmodifiable(
      snapshot.docs.map((doc) => TourDocument.decode(doc.id, doc.data())),
    );
  }

  Future<TourPackage> savePackage(
    TourPackage package, {
    required bool creating,
  }) async {
    package.validate();
    final ref = _packages.doc(package.id);
    await db.runTransaction<void>((transaction) async {
      final current = await transaction.get(ref);
      if (creating) {
        if (current.exists) throw StateError('Package ID already exists.');
      } else {
        if (!current.exists) throw StateError('Package no longer exists.');
        final previous = TourDocument.decode(ref.id, current.data()!);
        if (package.version != previous.version + 1 ||
            package.createdAt.toUtc() != previous.createdAt.toUtc()) {
          throw StateError(
            'Package changed elsewhere. Reload it before saving.',
          );
        }
      }
      transaction.set(
        ref,
        _encodePackage(package, current.exists ? current.data() : null),
      );
    });
    final saved = await ref.get(_server);
    if (!saved.exists || saved.data() == null) {
      throw StateError('Package save was not confirmed by the server.');
    }
    return TourDocument.decode(saved.id, saved.data()!);
  }

  Future<TourPackage> archivePackage(String id) async {
    final ref = _packages.doc(id);
    await db.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(ref);
      if (!snapshot.exists) throw StateError('Package no longer exists.');
      final previousData = snapshot.data()!;
      final old = TourDocument.decode(ref.id, previousData);
      final archived = _copyPackage(
        old,
        status: TourPackageStatus.unpublished,
        archiveStatus: TourArchiveStatus.archived,
        updatedAt: DateTime.now().toUtc(),
        version: old.version + 1,
      );
      transaction.set(ref, _encodePackage(archived, previousData));
    });
    final snapshot = await ref.get(_server);
    if (!snapshot.exists || snapshot.data() == null) {
      throw StateError('Package archive was not confirmed by the server.');
    }
    final result = TourDocument.decode(snapshot.id, snapshot.data()!);
    if (result.archiveStatus != TourArchiveStatus.archived) {
      throw StateError('Package archive was not confirmed by the server.');
    }
    return result;
  }

  Future<List<Submission<TourApplication>>> applications() =>
      _enquiries(enquiry.applications);

  Future<List<Submission<CustomTourRequest>>> customRequests() =>
      _enquiries(enquiry.customRequests);

  Future<List<Submission<T>>> _enquiries<T extends EnquiryDraft>(
    enquiry.EnquiryType<T> type,
  ) async {
    final snapshot = await db.collection(type.path).get(_server);
    if (snapshot.metadata.isFromCache || snapshot.metadata.hasPendingWrites) {
      throw StateError('Server-confirmed enquiry data is required.');
    }
    final records = snapshot.docs.map((doc) {
      final data = Map<String, dynamic>.from(doc.data());
      if (data['id'] != doc.id) {
        throw StateError('Invalid enquiry reference.');
      }
      for (final key in [
        'arrivalDate',
        'departureDate',
        'createdAt',
        'updatedAt',
      ]) {
        if (data[key] case final Timestamp timestamp) {
          data[key] = timestamp.toDate().toUtc().toIso8601String();
        }
      }
      return Submission<T>.fromJson(data, type.decode);
    }).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List.unmodifiable(records);
  }

  Future<Submission<T>> review<T extends EnquiryDraft>(
    enquiry.EnquiryType<T> type,
    String id,
    EnquiryStatus next,
  ) async {
    final ref = db.collection(type.path).doc(id);
    final auth = FirebaseAuth.instanceFor(app: db.app);
    await db.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(ref);
      if (!snapshot.exists) throw StateError('Enquiry no longer exists.');
      final current = _decode<T>(snapshot, type);
      final userId = auth.currentUser?.uid;
      if (userId == current.request.details.ownerUid) {
        throw StateError('You cannot review your own enquiry.');
      }
      if (!current.status.canReviewAs(next)) {
        throw StateError('This status transition is not permitted.');
      }
      transaction.update(ref, {
        'status': next.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
    final snapshot = await ref.get(_server);
    if (!snapshot.exists) throw StateError('Enquiry no longer exists.');
    final result = _decode<T>(snapshot, type);
    if (result.status != next) {
      throw StateError(
        'Enquiry status update was not confirmed by the server.',
      );
    }
    return result;
  }

  Submission<T> _decode<T extends EnquiryDraft>(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
    enquiry.EnquiryType<T> type,
  ) {
    final data = Map<String, dynamic>.from(snapshot.data()!);
    if (data['id'] != snapshot.id) {
      throw StateError('Invalid enquiry reference.');
    }
    for (final key in [
      'arrivalDate',
      'departureDate',
      'createdAt',
      'updatedAt',
    ]) {
      if (data[key] case final Timestamp timestamp) {
        data[key] = timestamp.toDate().toUtc().toIso8601String();
      }
    }
    return Submission<T>.fromJson(data, type.decode);
  }
}

Map<String, dynamic> _encodePackage(
  TourPackage package,
  Map<String, dynamic>? previous,
) {
  final encoded = TourDocument.encode(package);
  for (final key in ['displayOrder', 'exchangeRateLabel']) {
    if (previous != null && previous.containsKey(key)) {
      encoded[key] = previous[key];
    }
  }
  return encoded;
}

TourPackage _copyPackage(
  TourPackage old, {
  TourPackageStatus? status,
  TourArchiveStatus? archiveStatus,
  DateTime? updatedAt,
  int? version,
}) => TourPackage(
  id: old.id,
  title: old.title,
  coverImageReference: old.coverImageReference,
  transportation: old.transportation,
  inclusions: old.inclusions,
  exclusions: old.exclusions,
  summary: old.summary,
  description: old.description,
  days: old.days,
  nights: old.nights,
  categoryIds: old.categoryIds,
  pricing: old.pricing,
  departures: old.departures,
  version: version ?? old.version,
  status: status ?? old.status,
  createdAt: old.createdAt,
  updatedAt: updatedAt ?? old.updatedAt,
  publishedAt: old.publishedAt,
  contentProvenance: old.contentProvenance,
  archiveStatus: archiveStatus ?? old.archiveStatus,
  whatsAppEnquiryContext: old.whatsAppEnquiryContext,
);
