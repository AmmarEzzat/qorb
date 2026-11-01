import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/view_model/record_model.dart';
import 'package:shafy/helper_function.dart';
import 'package:shafy/utils/dialog_utils.dart';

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
  StreamSubscription? _recordsSubscription;
  String? _listenKey;

  void _cancelSubscription() {
    _recordsSubscription?.cancel();
    _recordsSubscription = null;
    _listenKey = null;
  }

  bool _isListening(String key) {
    return _listenKey == key &&
        _recordsSubscription != null &&
        state is RecordsSuccess;
  }

  @override
  Future<void> close() {
    _cancelSubscription();
    return super.close();
  }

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

      if (fcmToken != null && fcmToken.toString().isNotEmpty) {
        sendFCMNotification(
          token: fcmToken.toString(),
          title: "💊 وصفة طبية جديدة",
          body: "Dr. $doctorName أرسل لك وصفة طبية جديدة",
        ).catchError((_) {});
      }

      // 1. إرجاع حالة النجاح لإغلاق الـ Loading Dialog بنجاح
      emit(PrescriptionSuccess());

      // 2. إعادة تحديث واستمرار الـ Stream في الخلفية لضمان بقاء الروشتات القائمة وإضافة الجديدة تلقائياً
      final currentUid = _auth.currentUser?.uid;
      _listenKey = null; // إعادة ضبط المفتاح لإجبار التحديث
      if (currentUid != null) {
        if (currentUid == doctorId) {
          getDoctorRecords(silent: true);
        } else if (currentUid == patientId) {
          getPatientRecords(silent: true);
        } else {
          getDoctorRecords(silent: true);
        }
      }
    } catch (e) {
      emit(RecordsError(DialogUtils.getFriendlyErrorMessage(e)));
    }
  }

  // جيب records المريض المقبولة (Real-time)
  void getPatientRecords({bool silent = false}) {
    try {
      final uid = _auth.currentUser!.uid;
      final key = 'patient_accepted_$uid';
      if (_isListening(key)) return;
      _cancelSubscription();
      _listenKey = key;
      if (!silent) emit(RecordsLoading());
      _recordsSubscription = _firestore
          .collection('records')
          .where('patientId', isEqualTo: uid)
          .where('status', isEqualTo: 'accepted')
          .orderBy('date', descending: true)
          .limit(20)
          .snapshots()
          .listen((snapshot) {
        final records = snapshot.docs
            .map((doc) => RecordModel.fromJson(doc.data(), doc.id))
            .where((r) => r.deletedByPatient == false)
            .toList();
        emit(RecordsSuccess(records));
      }, onError: (e) {
        emit(RecordsError(e.toString()));
      });
    } catch (e) {
      emit(RecordsError(e.toString()));
    }
  }

  // جيب records المريض المعلقة (Real-time)
  void getPendingRecords({bool silent = false}) {
    try {
      final uid = _auth.currentUser!.uid;
      final key = 'patient_pending_$uid';
      if (_isListening(key)) return;
      _cancelSubscription();
      _listenKey = key;
      if (!silent) emit(RecordsLoading());
      _recordsSubscription = _firestore
          .collection('records')
          .where('patientId', isEqualTo: uid)
          .where('status', isEqualTo: 'pending')
          .limit(25)
          .snapshots()
          .listen((snapshot) {
        final records = snapshot.docs
            .map((doc) => RecordModel.fromJson(doc.data(), doc.id))
            .where((r) => r.deletedByPatient == false)
            .toList();
        emit(RecordsSuccess(records));
      }, onError: (e) {
        emit(RecordsError(e.toString()));
      });
    } catch (e) {
      emit(RecordsError(e.toString()));
    }
  }

  // رفض الروشتة
  void rejectRecord(String recordId) async {
    try {
      await _firestore
          .collection('records')
          .doc(recordId)
          .update({
        'status': 'rejected',
      });
      // لا نحتاج لاستدعاء getPendingRecords يدوياً لأن الـ Stream سيقوم بذلك
    } catch (e) {
      emit(RecordsError(e.toString()));
    }
  }

  // جيب records الدكتور (Real-time)
  void getDoctorRecords({bool silent = false}) {
    try {
      final uid = _auth.currentUser!.uid;
      final key = 'doctor_$uid';
      if (_isListening(key)) return;
      _cancelSubscription();
      _listenKey = key;
      if (!silent) emit(RecordsLoading());
      _recordsSubscription = _firestore
          .collection('records')
          .where('doctorId', isEqualTo: uid)
          .orderBy('date', descending: true)
          .limit(25)
          .snapshots()
          .listen((snapshot) {
        final records = snapshot.docs
            .map((doc) => RecordModel.fromJson(doc.data(), doc.id))
            .where((r) => r.deletedByDoctor == false)
            .toList();
        emit(RecordsSuccess(records));
      }, onError: (e) {
        emit(RecordsError(e.toString()));
      });
    } catch (e) {
      emit(RecordsError(e.toString()));
    }
  }

  void acceptRecord(String recordId) async {
    try {
      await _firestore
          .collection('records')
          .doc(recordId)
          .update({
        'status': 'accepted',
      });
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
    } catch (e) {
      emit(RecordsError(e.toString()));
    }
  }

  void deletePatientRecord(String recordId) async {
    try {
      await _firestore
          .collection('records')
          .doc(recordId)
          .update({
        'deletedByPatient': true,
      });
    } catch (e) {
      emit(RecordsError(e.toString()));
    }
  }
}