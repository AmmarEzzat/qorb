import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:shafy/core/notifications/notification_service.dart';
import 'package:shafy/core/server/server_configuration.dart';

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
            title: message.notification!.title ?? 'Shafy',
            body: message.notification!.body ?? '',
          );
        }
      });

      FirebaseAuth.instance.authStateChanges().listen((user) async {
        if (user != null) {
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
}
