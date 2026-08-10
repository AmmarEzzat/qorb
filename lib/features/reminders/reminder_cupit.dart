import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/notification/notification_services.dart';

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

  void getReminders() async {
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
    emit(ReminderLoading());
    try {
      final uid = _auth.currentUser!.uid;

      List<int> notifIds = [];
      for (int i = 0; i < times.length; i++) {
        final parts = times[i].split(':');
        final hour = int.tryParse(parts[0]) ?? 8;
        final minute = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;
        final id = (uid.hashCode.abs() + medicineName.hashCode.abs() + i)
            % 2147483647;
        notifIds.add(id);

        await NotificationService.scheduleDailyNotification(
          id: id,
          medicineName: medicineName,
          dose: dose,
          hour: hour,
          minute: minute,
        );
      }

      await _firestore.collection('reminders').add({
        'patientId': uid,
        'medicineName': medicineName,
        'dose': dose,
        'frequency': frequency,
        'times': times,
        'durationDays': durationDays,
        'startDate': Timestamp.now(),
        'endDate': Timestamp.fromDate(
            DateTime.now().add(Duration(days: durationDays))),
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