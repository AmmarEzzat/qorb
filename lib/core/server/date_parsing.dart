import 'package:cloud_firestore/cloud_firestore.dart';

/// Shared date parsing for Firestore Timestamps / ISO strings / DateTime.
abstract final class DateParsing {
  static DateTime? parse(dynamic val) {
    if (val == null) return null;
    if (val is Timestamp) return val.toDate();
    if (val is DateTime) return val;
    if (val is String && val.trim().isNotEmpty) {
      try {
        return DateTime.parse(val.trim());
      } catch (_) {}
    }
    return null;
  }
}
