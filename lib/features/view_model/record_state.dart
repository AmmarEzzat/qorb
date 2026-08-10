import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/notification/notification_services.dart';
import 'package:shafy/features/view_model/record_model.dart';
import 'package:shafy/helper_function.dart';

abstract class RecordsState {}
class PrescriptionSuccess extends RecordsState {}
class RecordsInitial extends RecordsState {}
class RecordsLoading extends RecordsState {}

class RecordsSuccess extends RecordsState {
  final List<RecordModel> records;
  RecordsSuccess(this.records);
}
class RecordsError extends RecordsState {
  final String message;
  RecordsError(this.message);
}

class RecordsCubit extends Cubit<RecordsState> {
  RecordsCubit() : super(RecordsInitial());

  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  void savePrescription({
    required String patientId,
    required String patientName,
    required String doctorId,
    required String doctorName,
    required String doctorSpecialization,
    required String diagnosis,
    required List<Map<String, dynamic>> medicines,
    String? notes,
    bool isFamilyMember = false,
    String familyMemberId = '',
    List<String> requiredTests = const [],
    List<String> requiredScans = const [],
    bool hasWoundCare = false,
    int woundChangeDays = 0,
    String woundCareInstructions = '',
    bool hasFollowUp = false,
    DateTime? followUpDate,
    int followUpDays = 0,
    String followUpNotes = '',
  }) async {
    emit(RecordsLoading());
    try {
      await _firestore.collection('records').add({
        'patientId': patientId,
        'patientName': patientName,
        'doctorId': doctorId,
        'doctorName': doctorName,
        'doctorSpecialization': doctorSpecialization,
        'diagnosis': diagnosis,
        'medicines': medicines,
        'notes': notes ?? '',
        'status': 'pending',
        'date': Timestamp.now(),
        'isFamilyMember': isFamilyMember,
        'familyMemberId': familyMemberId,
        'requiredTests': requiredTests,
        'requiredScans': requiredScans,
        'hasWoundCare': hasWoundCare,
        'woundChangeDays': woundChangeDays,
        'woundCareInstructions': woundCareInstructions,
        'hasFollowUp': hasFollowUp,
        'followUpDate': followUpDate != null ? Timestamp.fromDate(followUpDate) : null,
        'followUpDays': followUpDays,
        'followUpNotes': followUpNotes,
        'notificationSent': false,
        'testResultUrls': [],
        'scanResultUrls': [],
        'deletedByDoctor': false,
        'deletedByPatient': false,
      });

      final patientDoc = await _firestore
          .collection('users')
          .doc(patientId)
          .get();
      final fcmToken = patientDoc.data()?['fcmToken'];

      if (fcmToken != null) {
        // بعت عبر FCM REST API
        await sendFCMNotification(
          token: fcmToken.toString(),
          title: "💊 وصفة طبية جديدة",
          body: "Dr. $doctorName أرسل لك وصفة طبية جديدة",
        );
      }

      emit(PrescriptionSuccess());
    } catch (e) {
      emit(RecordsError(e.toString()));
    }
  }
  // جيب records المريض المقبولة
  void getPatientRecords() async {
    emit(RecordsLoading());
    try {
      final uid = _auth.currentUser!.uid;
      final result = await _firestore
          .collection('records')
          .where('patientId', isEqualTo: uid)
          .where('status', isEqualTo: 'accepted')
          .orderBy('date', descending: true)
          .get();

      final records = result.docs
          .map((doc) => RecordModel.fromJson(doc.data(), doc.id))
          .where((r) => r.deletedByPatient == false) // فلتر محلي بدل Firestore
          .toList();
      emit(RecordsSuccess(records));
    } catch (e) {
      emit(RecordsError(e.toString()));
    }
  }

  // جيب records المريض المعلقة
  void getPendingRecords() async {
    emit(RecordsLoading());
    try {
      final uid = _auth.currentUser!.uid;
      final result = await _firestore
          .collection('records')
          .where('patientId', isEqualTo: uid)
          .where('status', isEqualTo: 'pending')
          .get();

      final records = result.docs
          .map((doc) => RecordModel.fromJson(doc.data(), doc.id))
          .where((r) => r.deletedByPatient == false) // فلتر محلي
          .toList();
      emit(RecordsSuccess(records));
    } catch (e) {
      emit(RecordsError(e.toString()));
    }
  }



  // رفض الروشتة
  void rejectRecord(String recordId) async {
    emit(RecordsLoading());

    try {
      await _firestore
          .collection('records')
          .doc(recordId)
          .update({
        'status': 'rejected',
      });

      getPendingRecords();

    } catch (e) {
      emit(RecordsError(e.toString()));
    }
  }

  // جيب records الدكتور
  void getDoctorRecords() async {
    emit(RecordsLoading());
    try {
      final uid = _auth.currentUser!.uid;
      final result = await _firestore
          .collection('records')
          .where('doctorId', isEqualTo: uid)
          .orderBy('date', descending: true)
          .get();

      final records = result.docs
          .map((doc) => RecordModel.fromJson(doc.data(), doc.id))
          .where((r) => r.deletedByDoctor == false) // فلتر محلي
          .toList();
      emit(RecordsSuccess(records));
    } catch (e) {
      emit(RecordsError(e.toString()));
    }
  }

// في records_cubit.dart
  void acceptRecord(String recordId) async {
    emit(RecordsLoading());

    try {
      await _firestore
          .collection('records')
          .doc(recordId)
          .update({
        'status': 'accepted',
      });

      getPendingRecords();

    } catch (e) {
      emit(RecordsError(e.toString()));
    }
  }
  void deleteRecord(String recordId) async {
    try {
      await _firestore
          .collection('records')
          .doc(recordId)
          .update({
        'deletedByDoctor': true,
      });
      // refresh بعد الحذف
      getDoctorRecords(); // لو الدكتور
    } catch (e) {
      emit(RecordsError(e.toString()));
    }
  }

// للمريض
  void deletePatientRecord(String recordId) async {
    try {
      await _firestore
          .collection('records')
          .doc(recordId)
          .update({
        'deletedByPatient': true,
      });
      getPatientRecords(); // refresh
    } catch (e) {
      emit(RecordsError(e.toString()));
    }
  }


}