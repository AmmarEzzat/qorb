import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/core/notifications/notification_service.dart';
import 'package:shafy/helper_function.dart';



abstract class PrescriptionState {}

class PrescriptionInitial extends PrescriptionState {}

class PrescriptionLoading extends PrescriptionState {}

class PrescriptionSuccess extends PrescriptionState {}

class PrescriptionError extends PrescriptionState {
  final String message;

  PrescriptionError(this.message);
}

class PrescriptionCubit extends Cubit<PrescriptionState> {
  PrescriptionCubit() : super(PrescriptionInitial());

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<void> savePrescription({

    required String patientId,
    required String patientName,
    required String doctorId,
    required String doctorName,
    required String doctorSpecialization,
    required String diagnosis,
    required List<Map<String, dynamic>> medicines,
    String notes = '',
    bool isFamilyMember = false,
    String familyMemberId = '',
    // ← جديد
    bool hasWoundCare = false,
    String woundCareInstructions = '',
    int woundChangeDays = 2,
    bool hasFollowUp = false,
    int followUpDays = 7,
    String followUpNotes = '',
    DateTime? followUpDate,
    List<String> requiredTests = const [],
    List<String> requiredScans = const [],
  }) async {
    emit(PrescriptionLoading());

    try {
      final currentUser = _auth.currentUser;

      if (currentUser == null) {
        emit(PrescriptionError('المستخدم غير مسجل الدخول'));
        return;
      }

      final followUpDateTime = DateTime.now().add(
        Duration(days: followUpDays),
      );

      final followUpDate = hasFollowUp
          ? Timestamp.fromDate(followUpDateTime)
          : null;

      await _firestore.collection('records').add({
        'patientId': patientId,
        'patientName': patientName,
        'doctorId': doctorId,
        'doctorName': doctorName,
        'doctorSpecialization': doctorSpecialization,
        'diagnosis': diagnosis,
        'medicines': medicines,
        'notes': notes,
        'status': 'pending',
        'date': Timestamp.now(),
        'isFamilyMember': isFamilyMember,
        'familyMemberId': familyMemberId,
        'deletedByDoctor': false,
        // ← جديد
        'hasWoundCare': hasWoundCare,
        'woundCareInstructions': woundCareInstructions,
        'woundChangeDays': woundChangeDays,
        'hasFollowUp': hasFollowUp,
        'followUpDays': followUpDays,
        'followUpNotes': followUpNotes,
        // 'followUpDate': followUpDate != null
        //     ? Timestamp.fromDate(followUpDate) : null,
        'requiredTests': requiredTests,
        'requiredScans': requiredScans,
        'testResultUrls': [],
        'scanResultUrls': [],
      });

      // FCM Notification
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

      if (hasFollowUp) {
        final reminderDateTime = followUpDateTime.subtract(
          const Duration(days: 1),
        );

        await NotificationService.scheduleAppointmentReminder(
          id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
          doctorName: doctorName,
          date: _getFollowUpDate(followUpDays),
          time: '09:00',
          scheduledTime: reminderDateTime,
        );
      }

      emit(PrescriptionSuccess());
    } catch (e) {
      emit(PrescriptionError(e.toString()));
    }

  }

  String _getFollowUpDate(int days) {
    final date = DateTime.now().add(Duration(days: days));
    return '${date.day}/${date.month}/${date.year}';
  }
}