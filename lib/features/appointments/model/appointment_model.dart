// lib/features/appointments/model/appointment_model.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/animation.dart';
import 'package:flutter/material.dart';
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
  final String? organizationId;
  final String? branchId;
  final String? branchName;
  final String? clinicId;
  final String? clinicName;
  final String? assignmentId;
  final double consultationFee;
  final bool hiddenFromOrg;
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
    this.organizationId,
    this.branchId,
    this.branchName,
    this.clinicId,
    this.clinicName,
    this.assignmentId,
    this.consultationFee = 0,
    this.hiddenFromOrg = false,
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
      organizationId: json['organizationId'],
      branchId: json['branchId'],
      branchName: json['branchName'],
      clinicId: json['clinicId'],
      clinicName: json['clinicName'],
      assignmentId: json['assignmentId'],
      consultationFee: (json['consultationFee'] ?? 0).toDouble(),
      hiddenFromOrg: json['hiddenFromOrg'] ?? false,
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
    'organizationId': organizationId,
    'branchId': branchId,
    'branchName': branchName,
    'clinicId': clinicId,
    'clinicName': clinicName,
    'assignmentId': assignmentId,
    'consultationFee': consultationFee,
    'hiddenFromOrg': hiddenFromOrg,
    'createdAt': Timestamp.fromDate(createdAt),
  };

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
