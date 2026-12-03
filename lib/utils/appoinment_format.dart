// lib/utils/appointment_format.dart
//
// تنسيق التاريخ والوقت المعروضين في شاشات المواعيد.
// القيم المخزنة في Firestore تفضل زي ما هي (yyyy-MM-dd و HH:mm).

const List<String> _monthsAr = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];

const List<String> _weekdaysAr = [
  'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد',
];

/// "2026-11-22" ← "الأحد 22 نوفمبر". لو التاريخ مش مفهوم بيرجّع النص زي ما هو.
String formatDateAr(String date) {
  final d = DateTime.tryParse(date);
  if (d == null) return date;
  return '${_weekdaysAr[d.weekday - 1]} ${d.day} ${_monthsAr[d.month - 1]}';
}

/// "17:30" ← "05:30 م". لو مش وقت (زي "حجز يدوي") بيرجّع النص زي ما هو.
String formatTimeAr(String time) {
  final parts = time.split(':');
  if (parts.length != 2) return time;
  final h = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  if (h == null || m == null) return time;
  final period = h >= 12 ? 'م' : 'ص';
  var hour = h % 12;
  if (hour == 0) hour = 12;
  return '${hour.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')} $period';
}