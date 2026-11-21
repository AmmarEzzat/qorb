import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shafy/core/server/collections.dart';
import 'package:shafy/features/view_model/user_model.dart';

abstract class DoctorRepository {
  Future<List<UserModel>> fetchDoctors({int limit = 20});
  Future<List<UserModel>> searchPatients(String query, {int limit = 20});
}

class FirebaseDoctorRepository implements DoctorRepository {
  final FirebaseFirestore _firestore;

  FirebaseDoctorRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  String _normalizeText(String text) {
    return text
        .toLowerCase()
        .trim()
        .replaceAll(RegExp(r'[أإآ]'), 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll(RegExp(r'[\u064B-\u0652]'), '');
  }

  @override
  Future<List<UserModel>> fetchDoctors({int limit = 100}) async {
    final snap = await _firestore
        .collection(AppCollections.users)
        .where('role', isEqualTo: 'doctor')
        .limit(limit)
        .get();

    var docs = snap.docs;
    if (docs.isEmpty) {
      final snapUpper = await _firestore
          .collection(AppCollections.users)
          .where('role', isEqualTo: 'Doctor')
          .limit(limit)
          .get();
      docs = snapUpper.docs;
    }

    return docs
        .map((doc) {
          final data = doc.data();
          if (data['isDeleted'] == true) return null;
          return UserModel.fromJson(data, doc.id);
        })
        .whereType<UserModel>()
        .where((d) =>
            d.listedInDoctorSearch != false &&
            d.organizationId == null &&
            d.isApproved == true)
        .toList();
  }

  @override
  Future<List<UserModel>> searchPatients(String query, {int limit = 100}) async {
    final q = _normalizeText(query);
    if (q.isEmpty) return [];

    final snap = await _firestore
        .collection(AppCollections.users)
        .where('role', isEqualTo: 'patient')
        .limit(limit)
        .get();

    var docs = snap.docs;
    if (docs.isEmpty) {
      final snapUpper = await _firestore
          .collection(AppCollections.users)
          .where('role', isEqualTo: 'Patient')
          .limit(limit)
          .get();
      docs = snapUpper.docs;
    }

    return docs
        .map((doc) => UserModel.fromJson(doc.data(), doc.id))
        .where((user) {
          final name = _normalizeText(user.name ?? '');
          final username = _normalizeText(user.username ?? '');
          final phone = (user.phone ?? '').trim();

          return name.contains(q) || username.contains(q) || phone.contains(q);
        })
        .toList();
  }
}
