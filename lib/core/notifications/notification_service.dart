import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:flutter_timezone/flutter_timezone.dart';

class NotificationService {
  static const String _androidNotificationIcon = 'notification_icon';

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;

  static Future<void> initBasicOnly() async {
    if (kIsWeb || _initialized) return;

    try {
      tz_data.initializeTimeZones();
      // اكتشاف المنطقة الزمنية للجهاز بدلاً من تثبيتها
      final dynamic tzRes = await FlutterTimezone.getLocalTimezone();
      String timeZoneName = tzRes.toString();
      try {
        tz.setLocalLocation(tz.getLocation(timeZoneName));
      } catch (_) {
        timeZoneName = 'Africa/Cairo';
        tz.setLocalLocation(tz.getLocation(timeZoneName));
      }

      const AndroidInitializationSettings androidSettings =
          AndroidInitializationSettings(_androidNotificationIcon);

      const InitializationSettings initSettings = InitializationSettings(
        android: androidSettings,
      );

      await _plugin.initialize(
        initSettings,
        onDidReceiveNotificationResponse: (details) {},
      );

      _initialized = true;
      print('Notification System Initialized for: $timeZoneName');
    } catch (e) {
      print('Notification init error: $e');
    }
  }

  static Future<void> requestPermissions() async {
    if (kIsWeb) return;
    try {
      final AndroidFlutterLocalNotificationsPlugin? androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();

      // طلب صلاحية الإشعارات
      await androidPlugin?.requestNotificationsPermission();

      // طلب صلاحية التنبيهات الدقيقة (Exact Alarm) للأندرويد 13+
      await androidPlugin?.requestExactAlarmsPermission();

      print('Notification Permissions Requested');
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


  static Future<List<int>> scheduleMedicineForDuration({
    required int baseId,
    required String medicineName,
    required String dose,
    required int hour,
    required int minute,
    required int durationDays,
    DateTime? startDate,
  }) async {
    if (kIsWeb || !_initialized) return [];

    final ids = <int>[];
    final now = tz.TZDateTime.now(tz.local);
    final start = startDate ?? DateTime.now();

    for (int day = 0; day < durationDays; day++) {
      final scheduled = tz.TZDateTime(
        tz.local,
        start.year,
        start.month,
        start.day + day,
        hour,
        minute,
      );

      // تخطي أي وقت عدّى
      if (scheduled.isBefore(now)) continue;

      final id = baseId + day;
      try {
        await _plugin.zonedSchedule(
          id,
          '💊 وقت الدواء',
          '$medicineName - $dose',
          scheduled,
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
          // مفيش matchDateTimeComponents هنا
        );
        ids.add(id);
      } catch (e) {
        print('Schedule notification error: $e');
      }
    }
    return ids;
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
      // استخدام المنطقة الزمنية المحلية بدلاً من تثبيت القاهرة
      final dynamic tzRes = await FlutterTimezone.getLocalTimezone();
      String timeZoneName = tzRes.toString();
      tz.Location local;
      try {
        local = tz.getLocation(timeZoneName);
      } catch (_) {
        local = tz.getLocation('Africa/Cairo');
      }

      final scheduledTZ = tz.TZDateTime(
        local,
        scheduledTime.year,
        scheduledTime.month,
        scheduledTime.day,
        scheduledTime.hour,
        scheduledTime.minute,
      );

      if (scheduledTZ.isBefore(tz.TZDateTime.now(local))) return;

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


  static Future<void> cancelNotification(int id) async {
    if (kIsWeb || !_initialized) return;
    try {
      await _plugin.cancel(id);
    } catch (_) {}
  }

  static Future<void> cancelAllNotifications() async {
    if (kIsWeb || !_initialized) return;
    try {
      await _plugin.cancelAll();
    } catch (_) {}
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
        final ids = List<dynamic>.from(doc.data()['notificationIds'] ?? []);
        for (var id in ids) {
          await cancelNotification(id as int);
        }
        await doc.reference.delete();
      }
    } catch (e) {
      print('Cancel reminders error: $e');
    }
  }
  Future<void> migrateNotificationsV2(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = 'notif_migrated_v2_$uid'; // لكل مستخدم على نفس الجهاز
      if (prefs.getBool(key) == true) return;

      final snap = await FirebaseFirestore.instance
          .collection('reminders')
          .where('patientId', isEqualTo: uid)
          .get(); // لو فشل هنا، مفيش cancelAll ولا flag، هيعيد المحاولة بعدين

      await NotificationService.cancelAllNotifications();

      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      int block = (now.millisecondsSinceEpoch ~/ 1000) % 10000000;

      for (final doc in snap.docs) {
        final data = doc.data();
        final end = data['endDate'];
        if (end is! Timestamp) continue;

        final e = end.toDate();
        final remaining =
            DateTime(e.year, e.month, e.day).difference(today).inDays;
        if (remaining <= 0) continue;

        final times = List<String>.from(data['times'] ?? const []);
        final newIds = <int>[];
        block++;

        for (int i = 0; i < times.length; i++) {
          final parts = times[i].split(':');
          final ids = await NotificationService.scheduleMedicineForDuration(
            baseId: block * 200 + (i * remaining),
            medicineName: data['medicineName'] ?? '',
            dose: data['dose'] ?? '',
            hour: int.tryParse(parts[0]) ?? 8,
            minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
            durationDays: remaining,
            startDate: now,
          );
          newIds.addAll(ids);
        }
        await doc.reference.update({'notificationIds': newIds});
      }

      await prefs.setBool(key, true);
    } catch (e) {
      debugPrint('Migration error: $e');
    }
  }
}
