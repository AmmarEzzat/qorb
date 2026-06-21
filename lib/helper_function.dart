import 'dart:convert';

import 'package:http/http.dart' as http;

Future<void> sendFCMNotification({
  required String token,
  required String title,
  required String body,
}) async {
  // محتاج Server Key من Firebase Console
  // Settings → Cloud Messaging → Server Key
  const serverKey = 'YOUR_SERVER_KEY';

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
  );
}