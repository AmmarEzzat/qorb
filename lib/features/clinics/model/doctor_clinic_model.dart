// lib/features/clinics/model/doctor_clinic_model.dart
//
// عيادة تابعة لدكتور مستقل. Collection: doctorClinics/{clinicId}
// (اسم مختلف عن clinics/doctorClinicAssignments بتوع المؤسسات عشان مفيش تعارض).

import 'package:cloud_firestore/cloud_firestore.dart';

/// جدول يوم واحد داخل العيادة (نفس شكل doctors/{id}/schedule/{day} القديم).
class ClinicDaySchedule {
  final bool isWorking;
  final String startTime; // HH:mm
  final String endTime; // HH:mm
  final int appointmentDuration; // بالدقايق

  const ClinicDaySchedule({
    this.isWorking = false,
    this.startTime = '09:00',
    this.endTime = '17:00',
    this.appointmentDuration = 30,
  });

  factory ClinicDaySchedule.fromJson(Map<String, dynamic> json) {
    return ClinicDaySchedule(
      isWorking: json['isWorking'] ?? false,
      startTime: json['startTime'] ?? '09:00',
      endTime: json['endTime'] ?? '17:00',
      appointmentDuration: json['appointmentDuration'] ?? 30,
    );
  }

  Map<String, dynamic> toJson() => {
    'isWorking': isWorking,
    'startTime': startTime,
    'endTime': endTime,
    'appointmentDuration': appointmentDuration,
  };

  ClinicDaySchedule copyWith({
    bool? isWorking,
    String? startTime,
    String? endTime,
    int? appointmentDuration,
  }) {
    return ClinicDaySchedule(
      isWorking: isWorking ?? this.isWorking,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      appointmentDuration: appointmentDuration ?? this.appointmentDuration,
    );
  }
}

class DoctorClinicModel {
  /// نفس ترتيب أيام DoctorScheduleScreen الحالية.
  static const List<String> dayKeys = [
    'Saturday',
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
  ];

  final String id;
  final String doctorId;
  final String name;
  final String governorate;
  final String area;

  /// عنوان نصي فقط (الخريطة والمسافة متأجلين).
  final String address;
  final double consultationFee;

  /// جاهزين لفتح بلد تانية بعدين من غير تغيير في الهيكل.
  final String country; // 'EG'
  final String currency; // 'EGP'

  final Map<String, ClinicDaySchedule> schedule;
  final bool isActive;
  final DateTime? createdAt;

  const DoctorClinicModel({
    required this.id,
    required this.doctorId,
    required this.name,
    this.governorate = '',
    this.area = '',
    this.address = '',
    this.consultationFee = 0,
    this.country = 'EG',
    this.currency = 'EGP',
    this.schedule = const {},
    this.isActive = true,
    this.createdAt,
  });

  static Map<String, ClinicDaySchedule> emptySchedule() => {
    for (final d in dayKeys) d: const ClinicDaySchedule(),
  };

  ClinicDaySchedule dayOf(String dayKey) =>
      schedule[dayKey] ?? const ClinicDaySchedule();

  List<String> get workingDays => dayKeys
      .where((d) => schedule[d]?.isWorking == true)
      .toList(growable: false);

  /// "المعادي، القاهرة"
  String get shortLocation => [area, governorate]
      .where((s) => s.trim().isNotEmpty)
      .join('، ');

  /// أقل سعر كشف بين عيادات الدكتور النشطة (للتخزين في users/{id}.minFee لاحقًا).
  static double? minFeeOf(Iterable<DoctorClinicModel> clinics) {
    final fees = clinics
        .where((c) => c.isActive && c.consultationFee > 0)
        .map((c) => c.consultationFee);
    if (fees.isEmpty) return null;
    return fees.reduce((a, b) => a < b ? a : b);
  }

  factory DoctorClinicModel.fromJson(Map<String, dynamic> json, String id) {
    final rawSchedule = json['schedule'];
    final schedule = <String, ClinicDaySchedule>{};
    if (rawSchedule is Map) {
      rawSchedule.forEach((key, value) {
        if (value is Map) {
          schedule[key.toString()] =
              ClinicDaySchedule.fromJson(Map<String, dynamic>.from(value));
        }
      });
    }

    return DoctorClinicModel(
      id: id,
      doctorId: json['doctorId'] ?? '',
      name: json['name'] ?? '',
      governorate: json['governorate'] ?? '',
      area: json['area'] ?? '',
      address: json['address'] ?? '',
      consultationFee: (json['consultationFee'] ?? 0).toDouble(),
      country: json['country'] ?? 'EG',
      currency: json['currency'] ?? 'EGP',
      schedule: schedule,
      isActive: json['isActive'] ?? true,
      createdAt: (json['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toJson() => {
    'doctorId': doctorId,
    'name': name,
    'governorate': governorate,
    'area': area,
    'address': address,
    'consultationFee': consultationFee,
    'country': country,
    'currency': currency,
    'schedule': schedule.map((k, v) => MapEntry(k, v.toJson())),
    'isActive': isActive,
    if (createdAt != null) 'createdAt': Timestamp.fromDate(createdAt!),
  };

  DoctorClinicModel copyWith({
    String? name,
    String? governorate,
    String? area,
    String? address,
    double? consultationFee,
    String? country,
    String? currency,
    Map<String, ClinicDaySchedule>? schedule,
    bool? isActive,
  }) {
    return DoctorClinicModel(
      id: id,
      doctorId: doctorId,
      name: name ?? this.name,
      governorate: governorate ?? this.governorate,
      area: area ?? this.area,
      address: address ?? this.address,
      consultationFee: consultationFee ?? this.consultationFee,
      country: country ?? this.country,
      currency: currency ?? this.currency,
      schedule: schedule ?? this.schedule,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
    );
  }
}