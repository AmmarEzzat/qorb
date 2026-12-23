import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:shafy/core/notifications/notification_service.dart';
import 'package:shafy/core/server/server_configuration.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Owns the Firebase and notification setup used during application startup.
///
/// Backend-specific setup is kept under `core/server` so it is easier to
/// identify when the app moves to another backend provider.
abstract final class FirebaseStartup {
  static Future<void> initialize() async {
    try {
      await Firebase.initializeApp(
        options: ServerConfiguration.firebaseOptions,
      );
    } on FirebaseException catch (e) {
      if (e.code != 'duplicate-app') {
        rethrow;
      }

      debugPrint('Firebase already initialized');
    }

    // تفعيل الكاش المحلي للهاتف فقط، لأن الويب يتطلب طريقة مختلفة تماماً
    if (!kIsWeb) {
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: true,
      );
    } else {
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: false, // الويب لا يحتاج كاش افتراضي يسبب تعارض
      );
    }

    await NotificationService.initBasicOnly();
  }


  static void setupBackgroundTasks() async {
    try {
      await NotificationService.requestPermissions();
      await FirebaseMessaging.instance.requestPermission();

      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        if (message.notification != null) {
          NotificationService.showInstantNotification(
            title: message.notification!.title ?? 'qorb',
            body: message.notification!.body ?? '',
          );
        }
      });

      FirebaseAuth.instance.authStateChanges().listen((user) async {
        if (user != null) {
          await migrateNotificationsV2(user.uid);
          final token = await FirebaseMessaging.instance.getToken();

          if (token != null) {
            final userRef = FirebaseFirestore.instance
                .collection(ServerConfiguration.usersCollection)
                .doc(user.uid);
            final userDoc = await userRef.get();

            if (userDoc.exists && userDoc.data()?['isDeleted'] != true) {
              await userRef.set({'fcmToken': token}, SetOptions(merge: true));
              debugPrint('FCM TOKEN SAVED => users/${user.uid}');
            } else {
              debugPrint('FCM SKIPPED => users/${user.uid} missing or deleted');
            }
          }
        }
      });

      final currentToken = await FirebaseMessaging.instance.getToken();
      debugPrint('FCM Token: $currentToken');
    } catch (e) {
      debugPrint('Notification setup error: $e');
    }
  }

  // ⬇️ هنا على مستوى الكلاس، بعد قفلة setupBackgroundTasks
  static bool _migrating = false;

  static Future<void> migrateNotificationsV2(String uid) async {
    if (_migrating) return;
    _migrating = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = 'notif_migrated_v2_$uid';
      if (prefs.getBool(key) == true) return;

      final snap = await FirebaseFirestore.instance
          .collection('reminders')
          .where('patientId', isEqualTo: uid)
          .get();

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
    } finally {
      _migrating = false;
    }
  }
}

