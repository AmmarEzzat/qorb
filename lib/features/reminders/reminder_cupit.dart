import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/core/notifications/notification_service.dart';

abstract class ReminderState {}
class ReminderInitial extends ReminderState {}
class ReminderLoading extends ReminderState {}
class ReminderSuccess extends ReminderState {
  final List<Map<String, dynamic>> reminders;
  ReminderSuccess(this.reminders);
}
class ReminderError extends ReminderState {
  final String message;
  ReminderError(this.message);
}

class ReminderCubit extends Cubit<ReminderState> {
  ReminderCubit() : super(ReminderInitial());

  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  Future<void> getReminders() async {
    emit(ReminderLoading());
    try {
      final uid = _auth.currentUser!.uid;
      final result = await _firestore
          .collection('reminders')
          .where('patientId', isEqualTo: uid)
          .get();

      final reminders = result.docs.map((doc) {
        final data = Map<String, dynamic>.from(doc.data());
        data['id'] = doc.id;
        return data;
      }).toList();

      emit(ReminderSuccess(reminders));
    } catch (e) {
      emit(ReminderError(e.toString()));
    }
  }

  Future<void> markTaken(String reminderId, String medicineName) async {
    try {
      final today = DateTime.now();
      final dateKey = "${today.year}-${today.month}-${today.day}";

      await _firestore
          .collection('reminders')
          .doc(reminderId)
          .update({'taken.$dateKey': true});

      getReminders();
    } catch (e) {
      emit(ReminderError(e.toString()));
    }
  }

  Future<void> addManualReminder({
    required String medicineName,
    required String dose,
    required int frequency,
    required List<String> times,
    int durationDays = 7,
  }) async {
    if (durationDays < 1 || durationDays > 30) {
      emit(ReminderError('المدة لازم تكون من 1 لـ 30 يوم'));
      return;
    }
    emit(ReminderLoading());
    try {
      final uid = _auth.currentUser!.uid;
      final startDate = DateTime.now();
      final endDate = DateTime(startDate.year, startDate.month, startDate.day + durationDays);

      // بلوك IDs فريد لكل تذكير (200 ID لكل ثانية، أقصى استخدام: 6 جرعات × 30 يوم = 180)
      final blockBase =
          ((DateTime.now().millisecondsSinceEpoch ~/ 1000) % 10000000) * 200;

      final List<int> notifIds = [];
      for (int i = 0; i < times.length; i++) {
        final parts = times[i].split(':');
        final hour = int.tryParse(parts[0]) ?? 8;
        final minute = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;

        final ids = await NotificationService.scheduleMedicineForDuration(
          baseId: blockBase + (i * durationDays),
          medicineName: medicineName,
          dose: dose,
          hour: hour,
          minute: minute,
          durationDays: durationDays,
          startDate: startDate,
        );
        notifIds.addAll(ids);
      }

      await _firestore.collection('reminders').add({
        'patientId': uid,
        'medicineName': medicineName,
        'dose': dose,
        'frequency': frequency,
        'times': times,
        'durationDays': durationDays,
        'startDate': Timestamp.fromDate(startDate),
        'endDate': Timestamp.fromDate(endDate),
        'isManual': true,
        'notificationIds': notifIds,
        'createdAt': Timestamp.now(),
        'taken': {},
      });

      getReminders();
    } catch (e) {
      emit(ReminderError(e.toString()));
    }
  }

  Future<void> deleteReminder(String reminderId, List<int> notifIds) async {
    try {
      for (final id in notifIds) {
        await NotificationService.cancelNotification(id);
      }
      await _firestore
          .collection('reminders')
          .doc(reminderId)
          .delete();

      getReminders();
    } catch (e) {
      emit(ReminderError(e.toString()));
    }
  }
}