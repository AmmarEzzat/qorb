/// Helpers for medicine course duration + adherence tracking.

int parseTimesPerDay(Map medicine) {
  final frequency = int.tryParse(medicine['frequency']?.toString() ?? '');
  if (frequency != null && frequency > 0) return frequency;

  final timing = medicine['timing']?.toString() ?? '';
  final match = RegExp(r'\d+').firstMatch(timing);
  if (match != null) {
    final parsed = int.tryParse(match.group(0)!);
    if (parsed != null && parsed > 0) return parsed;
  }
  return 1;
}

/// Parses duration like "7 أيام", "اسبوع", "14 يوم" → days.
int parseDurationDays(String? duration) {
  if (duration == null || duration.trim().isEmpty) return 7;

  final text = duration.trim().toLowerCase();

  // التحقق من وجود رقم صريح أولاً
  final numMatch = RegExp(r'(\d+)').firstMatch(text);
  if (numMatch != null) {
    final days = int.tryParse(numMatch.group(1)!);
    if (days != null && days > 0) return days;
  }

  if (text.contains('أسبوعين') || text.contains('اسبوعين')) return 14;
  if (text.contains('أسبوع') || text.contains('اسبوع')) return 7;
  if (text.contains('شهر')) return 30;

  return 7;
}

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Day number within the course (1-based). 0 if before start.
int courseDayNumber(DateTime startDate, {DateTime? now}) {
  final start = dateOnly(startDate);
  final today = dateOnly(now ?? DateTime.now());
  final diff = today.difference(start).inDays;
  if (diff < 0) return 0;
  return diff + 1;
}

bool isMedicineActive(DateTime startDate, int durationDays, {DateTime? now}) {
  if (durationDays <= 0) return true;
  final day = courseDayNumber(startDate, now: now);
  return day >= 1 && day <= durationDays;
}

/// Expected doses from day 1 through today (inclusive), capped by duration.
int expectedDosesSoFar({
  required DateTime startDate,
  required int durationDays,
  required int timesPerDay,
  DateTime? now,
}) {
  final day = courseDayNumber(startDate, now: now);
  if (day < 1) return 0;
  final daysCounted = durationDays > 0
      ? day.clamp(0, durationDays)
      : day;
  return daysCounted * timesPerDay;
}

int adherencePercent({
  required int totalTaken,
  required int expected,
}) {
  if (expected <= 0) return 0;
  final pct = ((totalTaken / expected) * 100).round();
  return pct.clamp(0, 100);
}

String adherenceDocId({
  required String patientId,
  required String recordId,
  required int medicineIndex,
}) =>
    '${patientId}_${recordId}_$medicineIndex';
