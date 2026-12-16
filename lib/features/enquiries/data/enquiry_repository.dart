import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/enquiry.dart';

abstract interface class EnquiryRepository<T extends EnquiryDraft> {
  String newId();
  Future<Submission<T>> submit(T request);
  Future<List<Submission<T>>> mine();
  Future<Submission<T>?> find(String id);
  Future<Submission<T>> withdraw(String id);
}

typedef TourApplicationRepository = EnquiryRepository<TourApplication>;
typedef CustomTourRequestRepository = EnquiryRepository<CustomTourRequest>;

class AccountScope {
  AccountScope(this.uid, this.currentUid, {this.project = 'local'});
  final String project;
  final String uid;
  final String? Function() currentUid;

  void check([String? owner]) {
    if (uid.isEmpty || currentUid() != uid || owner != null && owner != uid) {
      throw StateError('Customer session changed');
    }
  }
}

class EnquiryType<T extends EnquiryDraft> {
  const EnquiryType(this.path, this.decode);
  final String path;
  final T Function(Json) decode;
}

const applications = EnquiryType<TourApplication>(
  'tourApplications',
  TourApplication.fromJson,
);
const customRequests = EnquiryType<CustomTourRequest>(
  'customTourRequests',
  CustomTourRequest.fromJson,
);

/// A retry must carry the original draft identifier and immutable content.
void checkRetry(EnquiryDraft requested, EnquiryDraft existing) {
  if (jsonEncode(requested.toJson()) != jsonEncode(existing.toJson())) {
    throw StateError('This submission ID belongs to a different enquiry');
  }
}

class FirestoreEnquiryRepository<T extends EnquiryDraft>
    implements EnquiryRepository<T> {
  FirestoreEnquiryRepository(this.db, this.type, this.account);
  final FirebaseFirestore db;
  final EnquiryType<T> type;
  final AccountScope account;
  CollectionReference<Map<String, dynamic>> get _collection =>
      db.collection(type.path);
  static const _server = GetOptions(source: Source.server);

  @override
  String newId() {
    account.check();
    return _collection.doc().id;
  }

  DocumentReference<Map<String, dynamic>> _ref(String id) {
    account.check();
    if (!RegExp(r'^[a-zA-Z0-9]{20}$').hasMatch(id)) {
      throw const FormatException('Invalid ID');
    }
    return _collection.doc(id);
  }

  Submission<T>? _read(DocumentSnapshot<Map<String, dynamic>> doc) {
    account.check();
    if (doc.metadata.isFromCache || doc.metadata.hasPendingWrites) {
      throw StateError('Server confirmation required');
    }
    final data = doc.data();
    if (data == null) return null;
    if (data['ownerUid'] != account.uid || data['id'] != doc.id) {
      throw StateError('Invalid ownership');
    }
    for (final key in [
      'arrivalDate',
      'departureDate',
      'createdAt',
      'updatedAt',
    ]) {
      if (data[key] case final Timestamp value) {
        data[key] = value.toDate().toUtc().toIso8601String();
      }
    }
    return Submission<T>.fromJson(data, type.decode);
  }

  @override
  Future<Submission<T>?> find(String id) async =>
      _read(await _ref(id).get(_server));

  @override
  Future<List<Submission<T>>> mine() async {
    account.check();
    final query = await _collection
        .where('ownerUid', isEqualTo: account.uid)
        .get(_server);
    account.check();
    if (query.metadata.hasPendingWrites || query.metadata.isFromCache) {
      throw StateError('Unconfirmed results');
    }
    return List.unmodifiable(query.docs.map((doc) => _read(doc)!));
  }

  @override
  Future<Submission<T>> submit(T request) async {
    final details = request.details;
    account.check(details.ownerUid);
    request.validate();
    final ref = _ref(details.id);
    // Transactions require connectivity. Never enqueue a blind offline set.
    await db.runTransaction<void>((tx) async {
      account.check();
      final existing = _read(await tx.get(ref));
      if (existing != null) {
        checkRetry(request, existing.request);
        return;
      }
      request.validate(submittingAt: DateTime.now().toUtc());
      tx.set(ref, {
        ...request.toJson(),
        'arrivalDate': details.arrivalDate,
        'departureDate': details.departureDate,
        'status': EnquiryStatus.submitted.name,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
    final saved = await find(details.id);
    if (saved == null) throw StateError('Submission unconfirmed');
    checkRetry(request, saved.request);
    return saved;
  }

  @override
  Future<Submission<T>> withdraw(String id) async {
    final ref = _ref(id);
    await db.runTransaction<void>((tx) async {
      account.check();
      final record = _read(await tx.get(ref));
      if (record == null) throw StateError('Unknown request');
      if (record.status == EnquiryStatus.withdrawn) return;
      if (!record.status.canWithdraw) {
        throw StateError('Review already complete');
      }
      tx.update(ref, {
        'status': 'withdrawn',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
    final result = await find(id);
    if (result?.status != EnquiryStatus.withdrawn) {
      throw StateError('Withdrawal unconfirmed');
    }
    return result!;
  }
}

/// Typed records and incomplete forms share a vault but never a cloud status.
class LocalEnquiryDraft<T extends EnquiryDraft> {
  LocalEnquiryDraft(
    this.type,
    this.account, {
    this.packageId,
    this.storage = const FlutterSecureStorage(
      aOptions: AndroidOptions(resetOnError: false),
    ),
  });
  final EnquiryType<T> type;
  final AccountScope account;
  final FlutterSecureStorage storage;
  final String? packageId;
  String get _base =>
      'enquiry.v1.${account.project}.${type.path}.${base64Url.encode(utf8.encode(account.uid))}';
  String get _key => packageId == null ? _base : '$_base.$packageId';

  Future<void> _write(String key, String value) async {
    account.check();
    await storage.write(key: key, value: value);
    if (await storage.read(key: key) != value) {
      throw StateError('Draft verification failed');
    }
    account.check();
  }

  Future<void> migrate() async {
    account.check();
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_base);
    if (raw == null) return;
    final old = type.decode(jsonDecode(raw) as Json);
    account.check(old.details.ownerUid);
    final encrypted = await storage.read(key: _base);
    if (encrypted != null && encrypted != raw) {
      throw StateError('Conflicting draft copies');
    }
    if (encrypted == null) await _write(_base, raw);
    account.check();
    if (prefs.getString(_base) != raw || !await prefs.remove(_base)) {
      throw StateError('Legacy draft cleanup failed');
    }
  }

  Future<Json?> readForm() async {
    await migrate();
    account.check();
    var raw = await storage.read(key: _key);
    if (packageId != null) {
      final original = await storage.read(key: _base);
      if (original != null) {
        final old = type.decode(jsonDecode(original) as Json);
        account.check(old.details.ownerUid);
        if (old is TourApplication && old.packageId == packageId) {
          if (raw != null && raw != original) {
            throw StateError('Conflicting tour drafts');
          }
          await _write(_key, original);
          await storage.delete(key: _base);
          raw = original;
        }
      }
    }
    account.check();
    if (raw == null) return null;
    final data = jsonDecode(raw) as Json;
    if (data['ownerUid'] != account.uid ||
        packageId != null && data['packageId'] != packageId) {
      throw StateError('Invalid draft scope');
    }
    return data;
  }

  Future<T?> load() async {
    final data = await readForm();
    return data == null || data['incomplete'] == true
        ? null
        : type.decode(data);
  }

  Future<void> saveForm(Json data) async {
    account.check();
    if (data['ownerUid'] != account.uid ||
        packageId != null && data['packageId'] != packageId) {
      throw StateError('Invalid draft scope');
    }
    await migrate();
    await _write(_key, jsonEncode(data));
  }

  Future<void> save(T draft) async {
    draft.validate();
    await saveForm(draft.toJson());
  }

  Future<void> clear() async {
    await migrate();
    account.check();
    await storage.delete(key: _key);
    account.check();
  }
}
