import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../model/appointment_model.dart';
import '../../../Screens/notification/notification_services.dart';

abstract class AppointmentState {}
class AppointmentInitial extends AppointmentState {}
class AppointmentLoading extends AppointmentState {}
class AppointmentSuccess extends AppointmentState {
  final List<AppointmentModel> appointments;
  AppointmentSuccess(this.appointments);
}
class AppointmentBooked extends AppointmentState {}
class AppointmentError extends AppointmentState {
  final String message;
  AppointmentError(this.message);
}
class ScheduleLoaded extends AppointmentState {
  final Map<String, dynamic> schedule;
  final List<String> availableSlots;
  ScheduleLoaded(this.schedule, this.availableSlots);
}
class ScheduleSaved extends AppointmentState {}

class AppointmentCubit extends Cubit<AppointmentState> {
  AppointmentCubit() : super(AppointmentInitial());

  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  // ← حفظ الـ schedule
  Future<void> saveSchedule({
    required String day,
    required bool isWorking,
    required String startTime,
    required String endTime,
    required int duration,
  }) async {
    try {
      final uid = _auth.currentUser!.uid;
      await _db
          .collection('doctors')
          .doc(uid)
          .collection('schedule')
          .doc(day)
          .set({
        'isWorking': isWorking,
        'startTime': startTime,
        'endTime': endTime,
        'appointmentDuration': duration,
      });
    } catch (e) {
      emit(AppointmentError(e.toString()));
    }
  }

  // ← جيب الـ schedule الموجود للدكتور
  Future<Map<String, Map<String, dynamic>>> getDoctorSchedule(
      String doctorId) async {
    try {
      final result = await _db
          .collection('doctors')
          .doc(doctorId)
          .collection('schedule')
          .get();

      final schedule = <String, Map<String, dynamic>>{};
      for (final doc in result.docs) {
        schedule[doc.id] = doc.data();
      }
      return schedule;
    } catch (e) {
      return {};
    }
  }

  // ← المواعيد المتاحة
  Future<void> getAvailableSlots({
    required String doctorId,
    required String date,
  }) async {
    emit(AppointmentLoading());
    try {
      final dayName = _getDayName(date);
      final scheduleDoc = await _db
          .collection('doctors')
          .doc(doctorId)
          .collection('schedule')
          .doc(dayName)
          .get();

      if (!scheduleDoc.exists ||
          scheduleDoc.data()?['isWorking'] != true) {
        emit(ScheduleLoaded({}, []));
        return;
      }

      final schedule = scheduleDoc.data()!;
      final duration =
      (schedule['appointmentDuration'] ?? 30) as int;
      final startTime = schedule['startTime'] as String;
      final endTime = schedule['endTime'] as String;

      // جيب المحجوزة
      final bookedSnap = await _db
          .collection('appointments')
          .where('doctorId', isEqualTo: doctorId)
          .where('date', isEqualTo: date)
          .get();

      final bookedTimes = bookedSnap.docs
          .where((d) =>
          ['pending', 'confirmed'].contains(d.data()['status']))
          .map((d) => d.data()['time'] as String)
          .toSet();

      final slots = _generateSlots(startTime, endTime, duration, date)
          .where((s) => !bookedTimes.contains(s))
          .toList();

      emit(ScheduleLoaded(schedule, slots));
    } catch (e) {
      emit(AppointmentError(e.toString()));
    }
  }

  // ← حجز موعد
// في AppointmentCubit - عدل bookAppointment

  Future<void> bookAppointment({
    required String doctorId,
    required String doctorName,
    required String doctorSpecialization,
    required String date,
    required String time,
    required String patientPhone,
    String? notes,
  }) async {
    emit(AppointmentLoading());
    try {
      final uid = _auth.currentUser!.uid;
      final userDoc = await _db.collection('users').doc(uid).get();
      final patientName = userDoc.data()?['name'] ?? '';
      final patientPhotoUrl = userDoc.data()?['photoUrl'];

      // حفظ الـ Appointment
      final aptDoc = await _db.collection('appointments').add({
        'doctorId': doctorId,
        'doctorName': doctorName,
        'doctorSpecialization': doctorSpecialization,
        'patientId': uid,
        'patientName': patientName,
        'patientPhotoUrl': patientPhotoUrl,
        'patientPhone': patientPhone,
        'date': date,
        'time': time,
        'status': 'pending',
        'notes': notes ?? '',
        'createdAt': Timestamp.now(),
      });

      // ← لو الموعد النهارده يتحط في الـ Queue تلقائي
      if (date == _today) {
        await _syncAppointmentToQueue(
          doctorId: doctorId,
          appointmentId: aptDoc.id,
          patientName: patientName,
          patientPhone: patientPhone,
          date: date,
          time: time,
        );
      }

      // ← Schedule تذكير قبل الموعد بساعة
      await _scheduleAppointmentReminder(
        patientName: patientName,
        doctorName: doctorName,
        date: date,
        time: time,
      );

      // Local notification للمريض
      await NotificationService.showInstantNotification(
        title: "✅ تم حجز موعدك",
        body: "موعدك مع Dr. $doctorName في $date الساعة $time",
      );

      emit(AppointmentBooked());
    } catch (e) {
      emit(AppointmentError(e.toString()));
    }
  }

// ← Schedule تذكير قبل الموعد بساعة
  Future<void> _scheduleAppointmentReminder({
    required String patientName,
    required String doctorName,
    required String date,
    required String time,
  }) async {
    try {
      final parts = time.split(':');
      final hour = int.parse(parts[0]);
      final minute = int.parse(parts[1]);
      final dateParts = date.split('-');
      final year = int.parse(dateParts[0]);
      final month = int.parse(dateParts[1]);
      final day = int.parse(dateParts[2]);

      // وقت الموعد
      final appointmentTime = DateTime(
          year, month, day, hour, minute);

      // ساعة قبل الموعد
      final reminderTime = appointmentTime.subtract(
          Duration(hours: 1));

      // لو التذكير في المستقبل
      if (reminderTime.isAfter(DateTime.now())) {
        await NotificationService.scheduleAppointmentReminder(
          id: date.hashCode + time.hashCode,
          doctorName: doctorName,
          date: date,
          time: time,
          scheduledTime: reminderTime,
        );
      }
    } catch (_) {}
  }


  // ← مواعيد الدكتور - بدون orderBy عشان مفيش index
  void getDoctorAppointments() async {
    emit(AppointmentLoading());
    try {
      final uid = _auth.currentUser!.uid;
      final result = await _db
          .collection('appointments')
          .where('doctorId', isEqualTo: uid)
          .get(); // ← شيل orderBy عشان يحتاج index

      final appointments = result.docs
          .map((d) => AppointmentModel.fromJson(d.data(), d.id))
          .toList();

      // Sort locally
      appointments.sort((a, b) {
        final dateCompare = b.date.compareTo(a.date);
        if (dateCompare != 0) return dateCompare;
        return a.time.compareTo(b.time);
      });

      emit(AppointmentSuccess(appointments));
    } catch (e) {
      emit(AppointmentError(e.toString()));
    }
  }

  // جيب مواعيد الدكتور للأسيستنت
  void getDoctorAppointmentsForAssistant(String doctorId) async {
    emit(AppointmentLoading());
    try {
      final result = await _db
          .collection('appointments')
          .where('doctorId', isEqualTo: doctorId)
          .get();

      final appointments = result.docs
          .map((d) => AppointmentModel.fromJson(d.data(), d.id))
          .toList();
      appointments.sort((a, b) => b.date.compareTo(a.date));
      emit(AppointmentSuccess(appointments));
    } catch (e) {
      emit(AppointmentError(e.toString()));
    }
  }

  // ← مواعيد المريض - بدون orderBy
  void getPatientAppointments() async {
    emit(AppointmentLoading());
    try {
      final uid = _auth.currentUser!.uid;
      final result = await _db
          .collection('appointments')
          .where('patientId', isEqualTo: uid)
          .get(); // ← شيل orderBy

      final appointments = result.docs
          .map((d) => AppointmentModel.fromJson(d.data(), d.id))
          .toList();

      // Sort locally
      appointments.sort((a, b) => b.date.compareTo(a.date));

      emit(AppointmentSuccess(appointments));
    } catch (e) {
      emit(AppointmentError(e.toString()));
    }
  }

  Future<void> confirmAppointment(String id,
      {String? doctorId}) async {
    try {
      final aptDoc =
          await _db.collection('appointments').doc(id).get();
      final aptData = aptDoc.data();

      await _db.collection('appointments')
          .doc(id).update({'status': 'confirmed'});

      if (aptData != null) {
        await _syncAppointmentToQueue(
          doctorId: aptData['doctorId'] as String,
          appointmentId: id,
          patientName: aptData['patientName'] ?? '',
          patientPhone: aptData['patientPhone'] ?? '',
          date: aptData['date'] ?? '',
          time: aptData['time'] ?? '',
        );
      }

      _refreshAppointments(doctorId);
    } catch (e) {
      emit(AppointmentError(e.toString()));
    }
  }

  Future<void> cancelAppointment(String id,
      {String? doctorId}) async {
    try {
      await _db.collection('appointments')
          .doc(id).update({'status': 'cancelled'});

      if (doctorId != null) {
        getDoctorAppointmentsForAssistant(doctorId);
      } else {
        final uid = _auth.currentUser!.uid;
        final doc = await _db.collection('users').doc(uid).get();
        final role = doc.data()?['role'] ?? '';
        if (role == 'doctor') {
          getDoctorAppointments();
        } else {
          getPatientAppointments();
        }
      }
    } catch (e) {
      emit(AppointmentError(e.toString()));
    }
  }

  Future<void> completeAppointment(String id,
      {String? doctorId}) async {
    try {
      await _db.collection('appointments')
          .doc(id).update({'status': 'completed'});
      _refreshAppointments(doctorId);
    } catch (e) {
      emit(AppointmentError(e.toString()));
    }
  }

  void _refreshAppointments(String? doctorId) {
    if (doctorId != null) {
      getDoctorAppointmentsForAssistant(doctorId);
    } else {
      getDoctorAppointments();
    }
  }

  String get _today {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}'
        '-${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> deleteAppointment(
      String appointmentId, {String? doctorId}) async {
    try {
      await _db.collection('appointments')
          .doc(appointmentId).delete();

      if (doctorId != null) {
        getDoctorAppointmentsForAssistant(doctorId);
      } else {
        final uid = _auth.currentUser!.uid;
        final userDoc = await _db.collection('users').doc(uid).get();
        final role = userDoc.data()?['role'];

        if (role == 'doctor') {
          getDoctorAppointments();
        } else {
          getPatientAppointments();
        }
      }
    } catch (e) {
      emit(AppointmentError(e.toString()));
    }
  }
  Future<void> _syncAppointmentToQueue({
    required String doctorId,
    required String appointmentId,
    required String patientName,
    required String patientPhone,
    required String date,
    required String time,
  }) async {
    if (date != _today) return;

    final existing = await _db
        .collection('queue')
        .where('doctorId', isEqualTo: doctorId)
        .where('date', isEqualTo: _today)
        .where('appointmentId', isEqualTo: appointmentId)
        .get();

    if (existing.docs.isNotEmpty) return;

    final queueDocs = await _db
        .collection('queue')
        .where('doctorId', isEqualTo: doctorId)
        .where('date', isEqualTo: _today)
        .get();

    await _db.collection('queue').add({
      'doctorId': doctorId,
      'date': _today,
      'patientName': patientName,
      'patientPhone': patientPhone,
      'appointmentId': appointmentId,
      'status': 'waiting',
      'orderNumber': queueDocs.docs.length + 1,
      'isManual': false,
      'time': time,
      'createdAt': Timestamp.now(),
    });
  }

  String _getDayName(String date) {
    final d = DateTime.parse(date);
    return ['Monday', 'Tuesday', 'Wednesday',
      'Thursday', 'Friday', 'Saturday', 'Sunday'][d.weekday - 1];
  }

  List<String> _generateSlots(
      String start, String end, int duration, String selectedDate) {
    final slots = <String>[];
    final sp = start.split(':');
    final ep = end.split(':');
    var cur = DateTime(2000, 1, 1,
        int.parse(sp[0]), int.parse(sp[1]));
    final endT = DateTime(2000, 1, 1,
        int.parse(ep[0]), int.parse(ep[1]));

    final now = DateTime.now();
    final todayStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final isToday = selectedDate == todayStr;

    while (cur.isBefore(endT)) {
      final slotStr = '${cur.hour.toString().padLeft(2, '0')}:'
          '${cur.minute.toString().padLeft(2, '0')}';

      bool isPast = false;
      if (isToday) {
        final slotTime = DateTime(
            now.year, now.month, now.day,
            cur.hour, cur.minute);
        // شيل الـ slot لو فاتت + 15 دقيقة grace period
        isPast = slotTime.isBefore(now.subtract(const Duration(minutes: 15)));
      }

      if (!isPast) {
        slots.add(slotStr);
      }
      cur = cur.add(Duration(minutes: duration));
    }
    return slots;
  }

}