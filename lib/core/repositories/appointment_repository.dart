import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shafy/features/appointments/model/appointment_model.dart';

abstract class AppointmentRepository {
  Future<List<String>> getAvailableSlots({
    required String doctorId,
    required String date,
  });

  Future<void> bookAppointment({
    required String doctorId,
    required String doctorName,
    required String doctorSpecialization,
    required String date,
    required String time,
    required String patientPhone,
    String? patientName,
    bool isForSelf = true,
    String? notes,
    String? organizationId,
    String? branchId,
    String? branchName,
    String? clinicId,
    String? clinicName,
    String? assignmentId,
    double? consultationFee,
  });

  Stream<List<AppointmentModel>> getDoctorAppointmentsStream(String doctorId, {int limit = 30});
  Stream<List<AppointmentModel>> getPatientAppointmentsStream(String patientId, {int limit = 25});
}

class FirebaseAppointmentRepository implements AppointmentRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  FirebaseAppointmentRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  @override
  Future<List<String>> getAvailableSlots({
    required String doctorId,
    required String date,
  }) async {
    final dayName = _getDayName(date);
    final scheduleDoc = await _firestore
        .collection('doctors')
        .doc(doctorId)
        .collection('schedule')
        .doc(dayName)
        .get();

    if (!scheduleDoc.exists || scheduleDoc.data()?['isWorking'] != true) {
      return [];
    }

    final schedule = scheduleDoc.data()!;
    final duration = (schedule['appointmentDuration'] ?? 30) as int;
    final startTime = schedule['startTime'] as String;
    final endTime = schedule['endTime'] as String;

    final bookedSnap = await _firestore
        .collection('appointments')
        .where('doctorId', isEqualTo: doctorId)
        .where('date', isEqualTo: date)
        .get();

    final bookedTimes = bookedSnap.docs
        .where((d) {
          final st = (d.data()['status'] ?? '').toString();
          return st != 'cancelled' && st != 'declined';
        })
        .map((d) => d.data()['time'] as String)
        .toSet();

    return _generateSlots(startTime, endTime, duration, date)
        .where((s) => !bookedTimes.contains(s))
        .toList();
  }

  @override
  Future<void> bookAppointment({
    required String doctorId,
    required String doctorName,
    required String doctorSpecialization,
    required String date,
    required String time,
    required String patientPhone,
    String? patientName,
    bool isForSelf = true,
    String? notes,
    String? organizationId,
    String? branchId,
    String? branchName,
    String? clinicId,
    String? clinicName,
    String? assignmentId,
    double? consultationFee,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception("يجب تسجيل الدخول أولاً لحجز موعد.");
    }

    // الأوثريزيشن والتحقق المزدوج
    final existingCheck = await _firestore
        .collection('appointments')
        .where('doctorId', isEqualTo: doctorId)
        .where('date', isEqualTo: date)
        .where('time', isEqualTo: time)
        .get();

    final activeApts = existingCheck.docs.where((doc) {
      final st = (doc.data()['status'] ?? '').toString();
      return st != 'cancelled' && st != 'declined';
    }).toList();

    if (activeApts.isNotEmpty) {
      throw Exception("عذراً، هذا الموعد تم حجزه للتو من مريض آخر. يرجى اختيار موعد آخر.");
    }

    final slotLockId = '${date}_${time.replaceAll(':', '-')}';
    final slotRef = _firestore
        .collection('doctors')
        .doc(doctorId)
        .collection('booked_slots')
        .doc(slotLockId);

    await _firestore.runTransaction((transaction) async {
      final slotSnap = await transaction.get(slotRef);
      if (slotSnap.exists && slotSnap.data()?['status'] == 'booked') {
        throw Exception("عذراً، هذا الموعد تم حجزه للتو من مريض آخر.");
      }

      transaction.set(slotRef, {
        'patientId': user.uid,
        'status': 'booked',
        'createdAt': FieldValue.serverTimestamp(),
      });

      final newAptRef = _firestore.collection('appointments').doc();
      transaction.set(newAptRef, {
        'doctorId': doctorId,
        'doctorName': doctorName,
        'doctorSpecialization': doctorSpecialization,
        'patientId': user.uid,
        'patientName': patientName ?? '',
        'patientPhone': patientPhone,
        'date': date,
        'time': time,
        'status': 'pending',
        'isForSelf': isForSelf,
        'notes': notes ?? '',
        'createdAt': Timestamp.now(),
        if (organizationId != null) 'organizationId': organizationId,
        if (branchId != null) 'branchId': branchId,
        if (branchName != null) 'branchName': branchName,
        if (clinicId != null) 'clinicId': clinicId,
        if (clinicName != null) 'clinicName': clinicName,
        if (assignmentId != null) 'assignmentId': assignmentId,
        if (consultationFee != null) 'consultationFee': consultationFee,
      });
    });
  }

  @override
  Stream<List<AppointmentModel>> getDoctorAppointmentsStream(String doctorId, {int limit = 30}) {
    return _firestore
        .collection('appointments')
        .where('doctorId', isEqualTo: doctorId)
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => AppointmentModel.fromJson(d.data(), d.id))
            .toList());
  }

  @override
  Stream<List<AppointmentModel>> getPatientAppointmentsStream(String patientId, {int limit = 25}) {
    return _firestore
        .collection('appointments')
        .where('patientId', isEqualTo: patientId)
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => AppointmentModel.fromJson(d.data(), d.id))
            .toList());
  }

  String _getDayName(String dateStr) {
    final d = DateTime.parse(dateStr);
    const names = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    return names[d.weekday - 1];
  }

  List<String> _generateSlots(String start, String end, int duration, String dateStr) {
    try {
      final slots = <String>[];
      final startParts = start.split(':');
      final endParts = end.split(':');
      var current = DateTime(2026, 1, 1, int.parse(startParts[0]), int.parse(startParts[1]));
      final endTime = DateTime(2026, 1, 1, int.parse(endParts[0]), int.parse(endParts[1]));

      while (current.isBefore(endTime)) {
        final slotStr =
            "${current.hour.toString().padLeft(2, '0')}:${current.minute.toString().padLeft(2, '0')}";
        slots.add(slotStr);
        current = current.add(Duration(minutes: duration));
      }
      return slots;
    } catch (_) {
      return [];
    }
  }
}
