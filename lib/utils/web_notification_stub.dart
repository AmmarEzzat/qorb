// lib/utils/web_notifications_stub.dart
// ← للموبايل

class WebNotifications {
  static Future<bool> requestPermission() async => false;
  static void show({
    required String title,
    required String body,
    String? icon,
  }) {}
}