import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
  FlutterLocalNotificationsPlugin();

  static Future<void> initBasicOnly() async {
    try {
      tz_data.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('Africa/Cairo'));

      const AndroidInitializationSettings androidSettings =
      AndroidInitializationSettings('@mipmap/ic_launcher');

      const InitializationSettings initSettings =
      InitializationSettings(android: androidSettings);

      await _plugin.initialize(
        initSettings,
        onDidReceiveNotificationResponse:
            (NotificationResponse details) {},
      );
    } catch (e) {
      print('Notification basic init error: $e');
    }
  }

  static Future<void> requestPermissions() async {
    try {
      final AndroidFlutterLocalNotificationsPlugin androidImplementation =
      _plugin.resolvePlatformSpecificImplementation()!;

      await androidImplementation.requestNotificationsPermission();
    } catch (e) {
      print('Notification permission error: $e');
    }
  }

  static Future<void> showInstantNotification({
    required String title,
    required String body,
  }) async {
    const AndroidNotificationDetails androidDetails =
    AndroidNotificationDetails(
      'prescription_channel',
      'Prescription Notifications',
      channelDescription: 'New prescription notifications',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );

    await _plugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      const NotificationDetails(android: androidDetails),
    );
  }

  static Future<void> scheduleDailyNotification({
    required int id,
    required String medicineName,
    required String dose,
    required int hour,
    required int minute,
  }) async {
    const AndroidNotificationDetails androidDetails =
    AndroidNotificationDetails(
      'medicine_channel',
      'Medicine Reminders',
      channelDescription: 'Daily medicine reminders',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );

    await _plugin.zonedSchedule(
      id,
      '💊 وقت الدواء',
      '$medicineName - $dose',
      _nextInstanceOfTime(hour, minute),
      const NotificationDetails(android: androidDetails),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
      UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  static tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final tz.Location cairo = tz.getLocation('Africa/Cairo');
    final tz.TZDateTime now = tz.TZDateTime.now(cairo);
    tz.TZDateTime scheduled = tz.TZDateTime(
        cairo, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  static Future<void> cancelNotification(int id) async {
    await _plugin.cancel(id);
  }

  static Future<void> cancelAllNotifications() async {
    await _plugin.cancelAll();
  }

  static Future<void> cancelMedicineReminders({
    required String patientId,
    required String medicineName,
  }) async {
    final reminders = await FirebaseFirestore.instance
        .collection('reminders')
        .where('patientId', isEqualTo: patientId)
        .where('medicineName', isEqualTo: medicineName)
        .get();

    for (var doc in reminders.docs) {
      final times = List<String>.from(doc.data()['times'] ?? []);
      for (int i = 0; i < times.length; i++) {
        await cancelNotification(
            doc.data()['notificationIds']?[i] ?? 0);
      }
      await doc.reference.delete();
    }
  }

  static Future<void> scheduleAppointmentReminder({
    required int id,
    required String doctorName,
    required String date,
    required String time,
    required DateTime scheduledTime,
  }) async {
    final cairo = tz.getLocation('Africa/Cairo');
    final scheduledTZ = tz.TZDateTime.from(scheduledTime, cairo);

    if (scheduledTZ.isBefore(tz.TZDateTime.now(cairo))) {
      return;
    }

    await _plugin.zonedSchedule(
      id,
      "⏰ تذكير موعد طبي",
      "موعدك مع د. $doctorName الساعة $time - باقي ساعة!",
      scheduledTZ,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'appointment_reminder',
          'Appointment Reminders',
          channelDescription: 'Reminders before appointments',
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
      UILocalNotificationDateInterpretation.absoluteTime,
    );
  }
}