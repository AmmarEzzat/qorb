import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shafy/core/server/collections.dart';

/// Soft-delete + archive helpers for user accounts.
///
/// Dashboard / Admin SDK should also delete the Firebase Auth user after
/// archiving, so the same email can register again. Self-delete uses
/// [deleteOwnAccount] which archives then calls `user.delete()`.
class AccountRepository {
  AccountRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection(AppCollections.users);

  CollectionReference<Map<String, dynamic>> get _deleted =>
      _db.collection(AppCollections.deletedAccounts);

  /// Marks the user as deleted and writes an audit row under deleted_accounts.
  ///
  /// Does **not** remove Firebase Auth by itself (needs Admin SDK on dashboard).
  /// Call this from a trusted admin path, or use [deleteOwnAccount] for self-service.
  Future<void> softDeleteUser({
    required String uid,
    required String reason,
    String? deletedBy,
  }) async {
    final userRef = _users.doc(uid);
    final snap = await userRef.get();
    final data = snap.data() ?? <String, dynamic>{};
    final email = (data['email'] ?? '').toString().trim().toLowerCase();

    final archive = <String, dynamic>{
      'previousUid': uid,
      'email': email,
      'role': data['role'],
      'name': data['name'],
      'organizationId': data['organizationId'],
      'snapshot': data,
      'deletionReason': reason,
      'deletedAt': FieldValue.serverTimestamp(),
      'deletedBy': deletedBy ?? 'admin',
      'canReRegister': true,
    };

    final archiveRef = email.isNotEmpty ? _deleted.doc(email) : _deleted.doc();
    await archiveRef.set(archive, SetOptions(merge: true));

    await userRef.set({
      'isDeleted': true,
      'deletionReason': reason,
      'deletedAt': FieldValue.serverTimestamp(),
      'isActive': false,
      'subscriptionActive': false,
      'applicationStatus': 'deleted',
      'listedInDoctorSearch': false,
    }, SetOptions(merge: true));
  }

  /// User-initiated delete: archive + soft-delete doc + remove Auth user.
  Future<void> deleteOwnAccount({required String reason}) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('لا يوجد مستخدم مسجل دخول لحذف الحساب');
    }

    await softDeleteUser(
      uid: user.uid,
      reason: reason,
      deletedBy: 'self',
    );

    try {
      await user.delete();
    } on FirebaseAuthException catch (e) {
      // Recent-login required — soft-delete already saved; surface to UI.
      if (e.code == 'requires-recent-login') {
        rethrow;
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> findDeletedByEmail(String email) async {
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty) return null;
    final doc = await _deleted.doc(normalized).get();
    if (!doc.exists) return null;
    return doc.data();
  }
}
