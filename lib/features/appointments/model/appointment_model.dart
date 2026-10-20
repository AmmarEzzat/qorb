// lib/features/appointments/model/appointment_model.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/animation.dart';
import 'package:flutter/material.dart';
import 'pre_exam_summary_model.dart';

class AppointmentModel {
  final String id;
  final String? patientPhotoUrl;
  final String doctorId;
  final String doctorName;
  final String doctorSpecialization;
  final String patientId;
  final String patientName;
  final String patientPhone;
  final String date;
  final String time;
  final String status;
  final String? notes;
  final bool isForSelf;
  final String? organizationId;
  final String? branchId;
  final String? branchName;
  final String? clinicId;
  final String? clinicName;
  final String? assignmentId;
  final double consultationFee;
  final bool hiddenFromOrg;
  final bool isRated;
  final PreExamSummaryModel? preExamSummary;
  final DateTime createdAt;

  AppointmentModel({
    required this.id,
    this.patientPhotoUrl,
    required this.doctorId,
    required this.doctorName,
    required this.doctorSpecialization,
    required this.patientId,
    required this.patientName,
    this.patientPhone = '',
    required this.date,
    required this.time,
    required this.status,
    this.notes,
    this.isForSelf = true,
    this.organizationId,
    this.branchId,
    this.branchName,
    this.clinicId,
    this.clinicName,
    this.assignmentId,
    this.consultationFee = 0,
    this.hiddenFromOrg = false,
    this.isRated = false,
    this.preExamSummary,
    required this.createdAt,
  });

  factory AppointmentModel.fromJson(Map<String, dynamic> json, String id) {
    return AppointmentModel(
      id: id,
      doctorId: json['doctorId'] ?? '',
      patientPhotoUrl: json['patientPhotoUrl'],
      doctorName: json['doctorName'] ?? '',
      doctorSpecialization: json['doctorSpecialization'] ?? '',
      patientId: json['patientId'] ?? '',
      patientName: json['patientName'] ?? '',
      patientPhone: json['patientPhone'] ?? '',
      date: json['date'] ?? '',
      time: json['time'] ?? '',
      status: json['status'] ?? 'pending',
      notes: json['notes'],
      isForSelf: json['isForSelf'] ?? true,
      organizationId: json['organizationId'],
      branchId: json['branchId'],
      branchName: json['branchName'],
      clinicId: json['clinicId'],
      clinicName: json['clinicName'],
      assignmentId: json['assignmentId'],
      consultationFee: (json['consultationFee'] ?? 0).toDouble(),
      hiddenFromOrg: json['hiddenFromOrg'] ?? false,
      isRated: json['isRated'] ?? false,
      preExamSummary: json['preExamSummary'] != null
          ? PreExamSummaryModel.fromJson(
              json['preExamSummary'] as Map<String, dynamic>)
          : null,
      createdAt: (json['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'doctorId': doctorId,
    'doctorName': doctorName,
    'doctorSpecialization': doctorSpecialization,
    'patientId': patientId,
    'patientName': patientName,
    'patientPhone': patientPhone,
    'date': date,
    'time': time,
    'status': status,
    'notes': notes ?? '',
    'isForSelf': isForSelf,
    'organizationId': organizationId,
    'branchId': branchId,
    'branchName': branchName,
    'clinicId': clinicId,
    'clinicName': clinicName,
    'assignmentId': assignmentId,
    'consultationFee': consultationFee,
    'hiddenFromOrg': hiddenFromOrg,
    'isRated': isRated,
    if (preExamSummary != null) 'preExamSummary': preExamSummary!.toJson(),
    'createdAt': Timestamp.fromDate(createdAt),
  };

  AppointmentModel copyWith({
    String? id,
    String? patientPhotoUrl,
    String? doctorId,
    String? doctorName,
    String? doctorSpecialization,
    String? patientId,
    String? patientName,
    String? patientPhone,
    String? date,
    String? time,
    String? status,
    String? notes,
    bool? isForSelf,
    String? organizationId,
    String? branchId,
    String? branchName,
    String? clinicId,
    String? clinicName,
    String? assignmentId,
    double? consultationFee,
    bool? hiddenFromOrg,
    bool? isRated,
    PreExamSummaryModel? preExamSummary,
    DateTime? createdAt,
  }) {
    return AppointmentModel(
      id: id ?? this.id,
      patientPhotoUrl: patientPhotoUrl ?? this.patientPhotoUrl,
      doctorId: doctorId ?? this.doctorId,
      doctorName: doctorName ?? this.doctorName,
      doctorSpecialization: doctorSpecialization ?? this.doctorSpecialization,
      patientId: patientId ?? this.patientId,
      patientName: patientName ?? this.patientName,
      patientPhone: patientPhone ?? this.patientPhone,
      date: date ?? this.date,
      time: time ?? this.time,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      isForSelf: isForSelf ?? this.isForSelf,
      organizationId: organizationId ?? this.organizationId,
      branchId: branchId ?? this.branchId,
      branchName: branchName ?? this.branchName,
      clinicId: clinicId ?? this.clinicId,
      clinicName: clinicName ?? this.clinicName,
      assignmentId: assignmentId ?? this.assignmentId,
      consultationFee: consultationFee ?? this.consultationFee,
      hiddenFromOrg: hiddenFromOrg ?? this.hiddenFromOrg,
      isRated: isRated ?? this.isRated,
      preExamSummary: preExamSummary ?? this.preExamSummary,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  String get statusAr => {
    'pending': 'في الانتظار ⏳',
    'confirmed': 'مؤكد ✅',
    'in_consultation': 'قيد الكشف 🩺',
    'completed': 'مكتمل 🏁',
    'cancelled': 'ملغي ❌',
  }[status] ?? status;

  Color get statusColor => {
    'pending': Colors.orange,
    'confirmed': Colors.green,
    'in_consultation': Colors.blue,
    'completed': Colors.teal,
    'cancelled': Colors.red,
  }[status] ?? Colors.grey;
}
