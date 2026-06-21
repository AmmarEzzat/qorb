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

      final slots = _generateSlots(startTime, endTime, duration)
          .where((s) => !bookedTimes.contains(s))
          .toList();

      emit(ScheduleLoaded(schedule, slots));
    } catch (e) {
      emit(AppointmentError(e.toString()));
    }
  }

  // ← حجز موعد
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

      await _db.collection('appointments').add({
        'doctorId': doctorId,
        'doctorName': doctorName,
        'doctorSpecialization': doctorSpecialization,
        'patientId': uid,
        'patientName': patientName,
        'patientPhone': patientPhone,
        'date': date,
        'time': time,
        'status': 'pending',
        'notes': notes ?? '',
        'createdAt': Timestamp.now(),
      });

      // Local notification
      await NotificationService.showInstantNotification(
        title: "✅ تم حجز موعدك",
        body: "موعدك مع Dr. $doctorName في $date الساعة $time",
      );

      emit(AppointmentBooked());
    } catch (e) {
      emit(AppointmentError(e.toString()));
    }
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

  Future<void> confirmAppointment(String id) async {
    try {
      await _db.collection('appointments')
          .doc(id).update({'status': 'confirmed'});
      getDoctorAppointments();
    } catch (e) {
      emit(AppointmentError(e.toString()));
    }
  }

  Future<void> cancelAppointment(String id) async {
    try {
      await _db.collection('appointments')
          .doc(id).update({'status': 'cancelled'});

      // جيب مواعيد المريض أو الدكتور حسب الـ role
      final uid = _auth.currentUser!.uid;
      final doc = await _db.collection('users').doc(uid).get();
      final role = doc.data()?['role'] ?? '';
      if (role == 'doctor') {
        getDoctorAppointments();
      } else {
        getPatientAppointments();
      }
    } catch (e) {
      emit(AppointmentError(e.toString()));
    }
  }

  Future<void> completeAppointment(String id) async {
    try {
      await _db.collection('appointments')
          .doc(id).update({'status': 'completed'});
      getDoctorAppointments();
    } catch (e) {
      emit(AppointmentError(e.toString()));
    }
  }

  String _getDayName(String date) {
    final d = DateTime.parse(date);
    return ['Monday', 'Tuesday', 'Wednesday',
      'Thursday', 'Friday', 'Saturday', 'Sunday'][d.weekday - 1];
  }

  List<String> _generateSlots(
      String start, String end, int duration) {
    final slots = <String>[];
    final sp = start.split(':');
    final ep = end.split(':');
    var cur = DateTime(2000, 1, 1,
        int.parse(sp[0]), int.parse(sp[1]));
    final endT = DateTime(2000, 1, 1,
        int.parse(ep[0]), int.parse(ep[1]));
    while (cur.isBefore(endT)) {
      slots.add(
          '${cur.hour.toString().padLeft(2, '0')}:'
              '${cur.minute.toString().padLeft(2, '0')}');
      cur = cur.add(Duration(minutes: duration));
    }
    return slots;
  }
}