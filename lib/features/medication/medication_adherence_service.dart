import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../utils/medicine_adherence.dart';

class MedicationAdherenceService {
  MedicationAdherenceService._();
  static final instance = MedicationAdherenceService._();

  final _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _firestore.collection('medication_adherence');

  Future<Map<String, dynamic>?> getLog({
    required String patientId,
    required String recordId,
    required int medicineIndex,
  }) async {
    final id = adherenceDocId(
      patientId: patientId,
      recordId: recordId,
      medicineIndex: medicineIndex,
    );
    final snap = await _col.doc(id).get();
    return snap.data();
  }

  /// Marks one dose taken for today. Returns updated daily + total counts.
  Future<({int takenToday, int totalTaken})> markDoseTaken({
    required String patientId,
    required String recordId,
    required int medicineIndex,
    required String medicineName,
    required String dose,
    required int timesPerDay,
    required int durationDays,
    required DateTime startDate,
    String? ownerName,
    String? familyMemberId,
  }) async {
    final id = adherenceDocId(
      patientId: patientId,
      recordId: recordId,
      medicineIndex: medicineIndex,
    );
    final todayKey = DateTime.now().toString().substring(0, 10);
    final ref = _col.doc(id);

    return _firestore.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final data = snap.data() ?? {};
      final daily =
          Map<String, dynamic>.from(data['dailyTaken'] as Map? ?? {});
      final takenToday = (daily[todayKey] as num?)?.toInt() ?? 0;
      final newToday = takenToday + 1;
      daily[todayKey] = newToday;

      int totalTaken = 0;
      for (final v in daily.values) {
        totalTaken += (v as num).toInt();
      }

      tx.set(
        ref,
        {
          'patientId': patientId,
          'recordId': recordId,
          'medicineIndex': medicineIndex,
          'medicineName': medicineName,
          'dose': dose,
          'timesPerDay': timesPerDay,
          'durationDays': durationDays,
          'startDate': Timestamp.fromDate(dateOnly(startDate)),
          if (ownerName != null) 'ownerName': ownerName,
          if (familyMemberId != null) 'familyMemberId': familyMemberId,
          'dailyTaken': daily,
          'totalTaken': totalTaken,
          'updatedAt': FieldValue.serverTimestamp(),
          'createdAt': data['createdAt'] ?? FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      return (takenToday: newToday, totalTaken: totalTaken);
    });
  }

  /// Loads adherence for current patient (for doctor/patient views).
  Future<List<Map<String, dynamic>>> getPatientAdherence(
      String patientId) async {
    final result =
        await _col.where('patientId', isEqualTo: patientId).get();
    return result.docs.map((d) {
      final data = Map<String, dynamic>.from(d.data());
      data['id'] = d.id;
      return data;
    }).toList();
  }

  String? currentUserId() => FirebaseAuth.instance.currentUser?.uid;
}
