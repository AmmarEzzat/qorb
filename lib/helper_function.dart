import 'dart:convert';

import 'package:http/http.dart' as http;

Future<void> sendFCMNotification({
  required String token,
  required String title,
  required String body,
}) async {
  if (token.isEmpty) return;
  try {
    const serverKey = 'YOUR_SERVER_KEY';
    if (serverKey == 'YOUR_SERVER_KEY') return;

    await http.post(
      Uri.parse('https://fcm.googleapis.com/fcm/send'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'key=$serverKey',
      },
      body: jsonEncode({
        'to': token,
        'notification': {
          'title': title,
          'body': body,
          'sound': 'default',
        },
        'priority': 'high',
      }),
    ).timeout(const Duration(seconds: 3));
  } catch (e) {
    // إخفاء خطأ الإشعار حتى لا يعطل إرسال الوصفة
  }
}