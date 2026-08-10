import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;

class NotificationService {
  static const String _androidNotificationIcon = 'notification_icon';

  static final FlutterLocalNotificationsPlugin _plugin =
  FlutterLocalNotificationsPlugin();

  static bool _initialized = false;

  static Future<void> initBasicOnly() async {
    if (kIsWeb || _initialized) return;

    try {
      tz_data.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('Africa/Cairo'));

      const AndroidInitializationSettings androidSettings =
      AndroidInitializationSettings(_androidNotificationIcon);

      const InitializationSettings initSettings =
      InitializationSettings(android: androidSettings);

      await _plugin.initialize(
        initSettings,
        onDidReceiveNotificationResponse: (details) {},
      );

      _initialized = true;
    } catch (e) {
      print('Notification init error: $e');
    }
  }

  static Future<void> requestPermissions() async {
    if (kIsWeb) return;
    try {
      final AndroidFlutterLocalNotificationsPlugin? androidPlugin =
      _plugin
          .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
      >();
      await androidPlugin?.requestNotificationsPermission();
    } catch (e) {
      print('Permission error: $e');
    }
  }

  static Future<void> showInstantNotification({
    required String title,
    required String body,
  }) async {
    if (kIsWeb || !_initialized) return;
    try {
      await _plugin.show(
        DateTime.now().millisecondsSinceEpoch ~/ 1000,
        title,
        body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'prescription_channel',
            'Prescription Notifications',
            icon: _androidNotificationIcon,
            importance: Importance.max,
            priority: Priority.high,
          ),
        ),
      );
    } catch (e) {
      print('Show notification error: $e');
    }
  }

  static Future<void> scheduleDailyNotification({
    required int id,
    required String medicineName,
    required String dose,
    required int hour,
    required int minute,
  }) async {
    if (kIsWeb || !_initialized) return;
    try {
      await _plugin.zonedSchedule(
        id,
        '💊 وقت الدواء',
        '$medicineName - $dose',
        _nextInstanceOfTime(hour, minute),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'medicine_channel',
            'Medicine Reminders',
            icon: _androidNotificationIcon,
            importance: Importance.max,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
        UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (e) {
      print('Schedule notification error: $e');
    }
  }

  static Future<void> scheduleAppointmentReminder({
    required int id,
    required String doctorName,
    required String date,
    required String time,
    required DateTime scheduledTime,
  }) async {
    if (kIsWeb || !_initialized) return;
    try {
      final cairo = tz.getLocation('Africa/Cairo');
      final scheduledTZ = tz.TZDateTime(
        cairo,
        scheduledTime.year,
        scheduledTime.month,
        scheduledTime.day,
        scheduledTime.hour,
        scheduledTime.minute,
      );

      if (scheduledTZ.isBefore(tz.TZDateTime.now(cairo))) return;

      await _plugin.zonedSchedule(
        id,
        "⏰ تذكير موعد طبي",
        "موعدك مع د. $doctorName الساعة $time - باقي ساعة!",
        scheduledTZ,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'appointment_reminder',
            'Appointment Reminders',
            icon: _androidNotificationIcon,
            importance: Importance.max,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
        UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      print('Schedule appointment reminder error: $e');
    }
  }

  static tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final cairo = tz.getLocation('Africa/Cairo');
    final now = tz.TZDateTime.now(cairo);
    tz.TZDateTime scheduled = tz.TZDateTime(
        cairo, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  static Future<void> cancelNotification(int id) async {
    if (kIsWeb || !_initialized) return;
    try { await _plugin.cancel(id); } catch (_) {}
  }

  static Future<void> cancelAllNotifications() async {
    if (kIsWeb || !_initialized) return;
    try { await _plugin.cancelAll(); } catch (_) {}
  }

  static Future<void> cancelMedicineReminders({
    required String patientId,
    required String medicineName,
  }) async {
    if (kIsWeb) return;
    try {
      final reminders = await FirebaseFirestore.instance
          .collection('reminders')
          .where('patientId', isEqualTo: patientId)
          .where('medicineName', isEqualTo: medicineName)
          .get();

      for (var doc in reminders.docs) {
        final ids = List<dynamic>.from(
            doc.data()['notificationIds'] ?? []);
        for (var id in ids) {
          await cancelNotification(id as int);
        }
        await doc.reference.delete();
      }
    } catch (e) {
      print('Cancel reminders error: $e');
    }
  }
}
