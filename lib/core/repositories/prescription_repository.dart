import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

abstract class PrescriptionRepository {
  Future<void> savePrescription(Map<String, dynamic> prescriptionData);
  Stream<QuerySnapshot> getSharedPrescriptionsStream(String doctorId, {int limit = 30});
}

class FirebasePrescriptionRepository implements PrescriptionRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  FirebasePrescriptionRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  @override
  Future<void> savePrescription(Map<String, dynamic> prescriptionData) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception("يجب تسجيل الدخول بكود دكتور مصرح له لكتابة الروشتة.");
    }

    await _firestore.collection('records').add({
      ...prescriptionData,
      'doctorId': user.uid,
      'createdAt': Timestamp.now(),
    });
  }

  @override
  Stream<QuerySnapshot> getSharedPrescriptionsStream(String doctorId, {int limit = 30}) {
    return _firestore
        .collection('shared_prescriptions')
        .where('toDoctorId', isEqualTo: doctorId)
        .orderBy('sharedAt', descending: true)
        .limit(limit)
        .snapshots();
  }
}
