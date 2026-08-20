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
  final String patientPhone; // ← ضيف
  final String date;
  final String time;
  final String status;
  final String? notes;
  final DateTime createdAt;

  AppointmentModel({
    required this.id,
    this.patientPhotoUrl,
    required this.doctorId,
    required this.doctorName,
    required this.doctorSpecialization,
    required this.patientId,
    required this.patientName,
    this.patientPhone = '', // ← ضيف
    required this.date,
    required this.time,
    required this.status,
    this.notes,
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
      patientPhone: json['patientPhone'] ?? '', // ← ضيف
      date: json['date'] ?? '',
      time: json['time'] ?? '',
      status: json['status'] ?? 'pending',
      notes: json['notes'],
      createdAt: (json['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'doctorId': doctorId,
    'doctorName': doctorName,
    'doctorSpecialization': doctorSpecialization,
    'patientId': patientId,
    'patientName': patientName,
    'patientPhone': patientPhone, // ← ضيف
    'date': date,
    'time': time,
    'status': status,
    'notes': notes ?? '',
    'createdAt': Timestamp.fromDate(createdAt),
  };

  String get statusAr => {
    'pending': 'قيد الانتظار ⏳',
    'confirmed': 'مؤكد ✅',
    'completed': 'مكتمل 🏁',
    'cancelled': 'ملغي ❌',
  }[status] ?? status;

  Color get statusColor => {
    'pending': Colors.orange,
    'confirmed': Colors.green,
    'completed': Colors.blue,
    'cancelled': Colors.red,
  }[status] ?? Colors.grey;
}