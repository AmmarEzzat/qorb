
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/core/notifications/notification_service.dart';
import 'package:shafy/utils/dialog_utils.dart';
import '../model/appointment_model.dart';
import '../model/pre_exam_summary_model.dart';
import 'package:shafy/features/clinics/model/doctor_clinic_model.dart';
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
  StreamSubscription? _appointmentSubscription;
  String? _listenKey;

  void _cancelSubscription() {
    _appointmentSubscription?.cancel();
    _appointmentSubscription = null;
    _listenKey = null;
  }

  bool _isListening(String key) {
    return _listenKey == key &&
        _appointmentSubscription != null &&
        state is AppointmentSuccess;
  }

  @override
  Future<void> close() {
    _cancelSubscription();
    return super.close();
  }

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
      emit(AppointmentError(DialogUtils.getFriendlyErrorMessage(e)));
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

  // ← المواعيد المتاحة (دكتور مستقل — من doctors/{uid}/schedule)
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
// ← جديد: المواعيد المتاحة لعيادة دكتور مستقل (الجدول جوه العيادة نفسها).
      // قفل الحجز بيفضل على مستوى الدكتور (booked_slots)، فالدكتور مينفعش
      // يتحجزله نفس الوقت في عيادتين.

      final schedule = scheduleDoc.data()!;
      final duration =
      (schedule['appointmentDuration'] ?? 30) as int;
      final startTime = schedule['startTime'] as String;
      final endTime = schedule['endTime'] as String;

      // جيب المحجوزة
      // الأوقات المحجوزة من booked_slots (من غير أي بيانات مرضى).
      // id كل وثيقة = <date>_<HH-mm> وبتتمسح أول ما الموعد يتلغي.
      final prefix = '${date}_';
      final bookedSnap = await _db
          .collection('doctors')
          .doc(doctorId)
          .collection('booked_slots')
          .where(FieldPath.documentId, isGreaterThanOrEqualTo: prefix)
          .where(FieldPath.documentId, isLessThan: '$prefix\uf8ff')
          .get();

      final bookedTimes = bookedSnap.docs
          .map((d) => d.id.substring(prefix.length).replaceFirst('-', ':'))
          .toSet();

      final slots = _generateSlots(startTime, endTime, duration, date)
          .where((s) => !bookedTimes.contains(s))
          .toList();

      emit(ScheduleLoaded(schedule, slots));
    } catch (e) {
      emit(AppointmentError(DialogUtils.getFriendlyErrorMessage(e)));
    }
  }

  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // ← جديد: المواعيد المتاحة لدكتور مؤسسي (organizationDoctor).
  // ملاحظة: دلوقتي بقى بيسحب المواعيد من جدول الدكتور العالمي
  // (doctors/{uid}/schedule) زي الدكتور المستقل بالظبط، لتوحيد النظام.
  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Future<void> getAvailableSlotsFromAssignment({
    required String doctorId,
    required String date,
    List<String>? workingDays,
    String? startTime,
    String? endTime,
    int? appointmentDuration,
  }) async {
    emit(AppointmentLoading());
    try {
      final hasTerms = (workingDays ?? const []).isNotEmpty &&
          (startTime ?? '').isNotEmpty &&
          (endTime ?? '').isNotEmpty;

      late final String sTime;
      late final String eTime;
      late final int duration;

      if (hasTerms) {
        if (!workingDays!.contains(_getDayCode(date))) {
          emit(ScheduleLoaded({}, []));
          return;
        }
        sTime = startTime!;
        eTime = endTime!;
        duration = appointmentDuration ?? 30;
      } else {
        final scheduleDoc = await _db
            .collection('doctors')
            .doc(doctorId)
            .collection('schedule')
            .doc(_getDayName(date))
            .get();
        if (!scheduleDoc.exists || scheduleDoc.data()?['isWorking'] != true) {
          emit(ScheduleLoaded({}, []));
          return;
        }
        final s = scheduleDoc.data()!;
        sTime = s['startTime'] as String;
        eTime = s['endTime'] as String;
        duration = (s['appointmentDuration'] ?? 30) as int;
      }

      final prefix = '${date}_';
      final bookedSnap = await _db
          .collection('doctors')
          .doc(doctorId)
          .collection('booked_slots')
          .where(FieldPath.documentId, isGreaterThanOrEqualTo: prefix)
          .where(FieldPath.documentId, isLessThan: '$prefix\uf8ff')
          .get();

      final bookedTimes = bookedSnap.docs
          .map((d) => d.id.substring(prefix.length).replaceFirst('-', ':'))
          .toSet();

      final slots = _generateSlots(sTime, eTime, duration, date)
          .where((s) => !bookedTimes.contains(s))
          .toList();

      emit(ScheduleLoaded({
        'startTime': sTime,
        'endTime': eTime,
        'appointmentDuration': duration,
      }, slots));
    } catch (e) {
      emit(AppointmentError(DialogUtils.getFriendlyErrorMessage(e)));
    }
  }
  Future<void> getAvailableSlotsForClinic({
    required String doctorId,
    required String date,
    required DoctorClinicModel clinic,
  }) async {
    emit(AppointmentLoading());
    try {
      final day = clinic.dayOf(_getDayName(date));
      if (!day.isWorking) {
        emit(ScheduleLoaded({}, []));
        return;
      }

      final prefix = '${date}_';
      final bookedSnap = await _db
          .collection('doctors')
          .doc(doctorId)
          .collection('booked_slots')
          .where(FieldPath.documentId, isGreaterThanOrEqualTo: prefix)
          .where(FieldPath.documentId, isLessThan: '$prefix\uf8ff')
          .get();

      final bookedTimes = bookedSnap.docs
          .map((d) => d.id.substring(prefix.length).replaceFirst('-', ':'))
          .toSet();

      final slots = _generateSlots(
          day.startTime, day.endTime, day.appointmentDuration, date)
          .where((s) => !bookedTimes.contains(s))
          .toList();

      emit(ScheduleLoaded({
        'startTime': day.startTime,
        'endTime': day.endTime,
        'appointmentDuration': day.appointmentDuration,
      }, slots));
    } catch (e) {
      emit(AppointmentError(DialogUtils.getFriendlyErrorMessage(e)));
    }
  }
  // نفس أكواد الأيام المستخدمة في doctorClinicAssignments (SAT/SUN/...)
  String _getDayCode(String date) {
    const codes = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
    final d = DateTime.parse(date);
    return codes[d.weekday - 1];
  }

  // ← حجز موعد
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
    // ← جديد: بيانات اختيارية، بتتحط بس لو الحجز مع دكتور مؤسسي.
    // مفيش تأثير على حجز الدكتور المستقل (بتفضل null زي ما هي).
    String? organizationId,
    String? branchId,
    String? branchName,
    String? clinicId,
    String? clinicName,
    String? assignmentId,
    double? consultationFee,
  }) async {
    emit(AppointmentLoading());
    try {
      final uid = _auth.currentUser!.uid;
      final userDoc = await _db.collection('users').doc(uid).get();
      final defaultPatientName = userDoc.data()?['name'] ?? '';
      final effectivePatientName =
      (patientName != null && patientName.trim().isNotEmpty)
          ? patientName.trim()
          : defaultPatientName;
      final patientPhotoUrl = userDoc.data()?['photoUrl'];

      // (اتشال فحص appointments: القفل الذري تحت + الـ rules بيمنعوا الحجز المزدوج)

      // مفتاح القفل الذري للسلوت لمنع الحجز المزدوج (Atomic Slot Lock)
      final slotLockId = '${date}_${time.replaceAll(':', '-')}';
      final slotRef = _db
          .collection('doctors')
          .doc(doctorId)
          .collection('booked_slots')
          .doc(slotLockId);

      DocumentReference? createdAptRef;

      // حجز الموعد بـ Transaction ذرية لمنع التعارض والحجز المزدوج في نفس الوقت
      await _db.runTransaction((transaction) async {
        // قفل/استحواذ السلوت المتاح المعتمد
        transaction.set(slotRef, {
          'patientId': uid,
          'status': 'booked',
          'createdAt': FieldValue.serverTimestamp(),
        });

        // حفظ الـ Appointment
        createdAptRef = _db.collection('appointments').doc();
        transaction.set(createdAptRef!, {
          'doctorId': doctorId,
          'doctorName': doctorName,
          'doctorSpecialization': doctorSpecialization,
          'patientId': uid,
          'patientName': effectivePatientName,
          'patientPhotoUrl': patientPhotoUrl,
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
          'consultationFee': ((consultationFee ?? 0) > 0)
              ? consultationFee
              : 150.0,
        });
      });


      // ملحوظة: المريض مابقاش يكتب في queue ولا clinicDailyStats (الـ rules بتمنع).
      // الـ queue بتتملي من الدكتور/المساعد (syncTodayAppointmentsToQueue و confirmAppointment).

      // ← Schedule تذكير قبل الموعد بساعة
      await _scheduleAppointmentReminder(
        patientName: effectivePatientName,
        doctorName: doctorName,
        date: date,
        time: time,
      );

      // Local notification للمريض
      await NotificationService.showInstantNotification(
        title: "✅ تم حجز موعدك",
        body: "موعدك مع Dr. $doctorName في $date الساعة $time",
      );

      _cancelSubscription();
      emit(AppointmentBooked());
    } catch (e) {
      emit(AppointmentError(DialogUtils.getFriendlyErrorMessage(e)));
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


  // ← مواعيد الدكتور (Real-time)
  void getDoctorAppointments({bool silent = false}) {
    try {
      final uid = _auth.currentUser!.uid;
      final key = 'doctor_$uid';
      if (_isListening(key)) return;
      _cancelSubscription();
      _listenKey = key;
      if (!silent) emit(AppointmentLoading());
      _appointmentSubscription = _db
          .collection('appointments')
          .where('doctorId', isEqualTo: uid)
          .limit(30)
          .snapshots()
          .listen((snapshot) {
        final appointments = snapshot.docs
            .map((d) => AppointmentModel.fromJson(d.data(), d.id))
            .toList();

        // Sort locally
        appointments.sort((a, b) {
          final dateCompare = b.date.compareTo(a.date);
          if (dateCompare != 0) return dateCompare;
          return a.time.compareTo(b.time);
        });

        emit(AppointmentSuccess(appointments));
      }, onError: (e) {
        emit(AppointmentError(DialogUtils.getFriendlyErrorMessage(e)));
      });
    } catch (e) {
      emit(AppointmentError(DialogUtils.getFriendlyErrorMessage(e)));
    }
  }

  // جيب مواعيد الدكتور للأسيستنت (Real-time)
  void getDoctorAppointmentsForAssistant(String doctorId, {bool silent = false}) {
    try {
      final key = 'assistant_$doctorId';
      if (_isListening(key)) return;
      _cancelSubscription();
      _listenKey = key;
      if (!silent) emit(AppointmentLoading());
      _appointmentSubscription = _db
          .collection('appointments')
          .where('doctorId', isEqualTo: doctorId)
          .limit(30)
          .snapshots()
          .listen((snapshot) {
        final appointments = snapshot.docs
            .map((d) => AppointmentModel.fromJson(d.data(), d.id))
            .toList();
        appointments.sort((a, b) => b.date.compareTo(a.date));
        emit(AppointmentSuccess(appointments));
      }, onError: (e) {
        emit(AppointmentError(DialogUtils.getFriendlyErrorMessage(e)));
      });
    } catch (e) {
      emit(AppointmentError(DialogUtils.getFriendlyErrorMessage(e)));
    }
  }

  // ← مواعيد المريض (Real-time)
  void getPatientAppointments({bool silent = false}) {
    try {
      final uid = _auth.currentUser!.uid;
      final key = 'patient_$uid';
      if (_isListening(key)) return;
      _cancelSubscription();
      _listenKey = key;
      if (!silent) emit(AppointmentLoading());
      _appointmentSubscription = _db
          .collection('appointments')
          .where('patientId', isEqualTo: uid)
          .limit(25)
          .snapshots()
          .listen((snapshot) {
        final appointments = snapshot.docs
            .map((d) => AppointmentModel.fromJson(d.data(), d.id))
            .toList();

        // Sort locally
        appointments.sort((a, b) => b.date.compareTo(a.date));

        emit(AppointmentSuccess(appointments));
      }, onError: (e) {
        emit(AppointmentError(DialogUtils.getFriendlyErrorMessage(e)));
      });
    } catch (e) {
      emit(AppointmentError(DialogUtils.getFriendlyErrorMessage(e)));
    }
  }

  void markAppointmentAsRatedLocal(String aptId) {
    if (state is AppointmentSuccess) {
      final currentList = (state as AppointmentSuccess).appointments;
      final updatedList = currentList.map((a) {
        if (a.id == aptId) {
          return a.copyWith(isRated: true);
        }
        return a;
      }).toList();
      emit(AppointmentSuccess(updatedList));
    }
  }

  Future<void> confirmAppointment(String id) async {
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
          clinicId: aptData['clinicId'] as String?,
          branchId: aptData['branchId'] as String?,
          organizationId: aptData['organizationId'] as String?,
        );
      }
      await _updateQueueStatusForAppointment(id, 'waiting');
      // لا نحتاج لعمل refresh لأن الـ Stream سيحدث البيانات تلقائياً
    } catch (e) {
      emit(AppointmentError(e.toString()));
    }
  }

  Future<void> _cleanupAppointmentEffects(String appointmentId) async {
    try {
      final doc = await _db.collection('appointments').doc(appointmentId).get();
      if (!doc.exists) return;
      final data = doc.data() ?? {};
      final date = data['date'] as String? ?? '';
      final time = data['time'] as String? ?? '';
      final doctorId = data['doctorId'] as String? ?? '';

      // 1. إلغاء الإشعار المجدول المحظور لمنع إرسال تذكير الموعد الملغى
      if (date.isNotEmpty && time.isNotEmpty) {
        final notificationId = date.hashCode + time.hashCode;
        await NotificationService.cancelNotification(notificationId);
      }

      // 2. إزالة قفل السلوت لإتاحته لمريض آخر
      if (doctorId.isNotEmpty && date.isNotEmpty && time.isNotEmpty) {
        final slotLockId = '${date}_${time.replaceAll(':', '-')}';
        await _db
            .collection('doctors')
            .doc(doctorId)
            .collection('booked_slots')
            .doc(slotLockId)
            .delete();
      }
    } catch (_) {}
  }

  Future<void> cancelAppointment(String id) async {
    try {
      await _cleanupAppointmentEffects(id);
      await _db.collection('appointments')
          .doc(id).update({'status': 'cancelled'});
      await _updateQueueStatusForAppointment(id, 'absent');
    } catch (e) {
      emit(AppointmentError(e.toString()));
    }
  }

  Future<void> completeAppointment(String id) async {
    try {
      await _db.collection('appointments')
          .doc(id).update({'status': 'completed'});
      await _updateQueueStatusForAppointment(id, 'done');
    } catch (e) {
      emit(AppointmentError(e.toString()));
    }
  }

  Future<void> _updateQueueStatusForAppointment(
    String appointmentId,
    String status,
  ) async {
    try {
      final appointmentDoc =
          await _db.collection('appointments').doc(appointmentId).get();
      final doctorId = appointmentDoc.data()?['doctorId'] as String?;
      if (doctorId == null || doctorId.isEmpty) return;

      // Include doctorId so Firestore rules can prove the caller owns this queue.
      final queueDocs = await _db
          .collection('queue')
          .where('doctorId', isEqualTo: doctorId)
          .get();
      final matchingQueueDocs = queueDocs.docs.where(
        (doc) => doc.data()['appointmentId'] == appointmentId,
      );
      final batch = _db.batch();
      var hasUpdates = false;
      for (final queueDoc in matchingQueueDocs) {
        batch.update(queueDoc.reference, {'status': status});
        hasUpdates = true;
      }
      if (hasUpdates) await batch.commit();
    } catch (_) {
      // Appointment status is the source of truth; queue sync is best-effort
      // for callers who may not have queue-management permission.
    }
  }

  String get _today {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}'
        '-${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> deleteAppointment(String appointmentId) async {
    try {
      await _cleanupAppointmentEffects(appointmentId);
      await _db.collection('appointments')
          .doc(appointmentId).delete();
    } catch (e) {
      emit(AppointmentError(e.toString()));
    }
  }

  Future<void> savePreExamSummary({
    required String appointmentId,
    required PreExamSummaryModel summary,
  }) async {
    try {
      await _db
          .collection('appointments')
          .doc(appointmentId)
          .update({'preExamSummary': summary.toJson()});
    } catch (e) {
      emit(AppointmentError(e.toString()));
    }
  }

  Future<void> hideAppointmentFromOrganization(String appointmentId) async {
    try {
      await _db.collection('appointments')
          .doc(appointmentId)
          .update({'hiddenFromOrg': true});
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
    String? clinicId,
    String? branchId,
    String? organizationId,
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
      if (clinicId != null) 'clinicId': clinicId,
      if (branchId != null) 'branchId': branchId,
      if (organizationId != null) 'organizationId': organizationId,
    });
  }

  /// ملخص يومي رخيص للعيادة — كتابة واحدة بدل عشرات count() في لوحة الأدمن
  Future<void> _bumpClinicDailyStats({
    required String clinicId,
    String? branchId,
    String? organizationId,
    required String date,
    int appointmentsDelta = 0,
    int waitingDelta = 0,
  }) async {
    try {
      final ref = _db.collection('clinicDailyStats').doc('${clinicId}_$date');
      await _db.runTransaction((tx) async {
        final snap = await tx.get(ref);
        final data = snap.data() ?? {};
        tx.set(ref, {
          'clinicId': clinicId,
          if (branchId != null) 'branchId': branchId,
          if (organizationId != null) 'organizationId': organizationId,
          'date': date,
          'appointmentsCount':
          (data['appointmentsCount'] as num? ?? 0) + appointmentsDelta,
          'waitingCount': (data['waitingCount'] as num? ?? 0) + waitingDelta,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      });
    } catch (_) {
      // الملخص مساعد — فشل التحديث مش لازم يكسر الحجز
    }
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
