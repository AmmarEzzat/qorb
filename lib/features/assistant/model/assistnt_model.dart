// lib/features/assistant/model/assistant_model.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AssistantPermissions {
  final bool viewAppointments;
  final bool manageAppointments;
  final bool manageWaitingList;
  final bool viewMedicalRecords;
  final bool editClinicSettings;
  final String? clinicId;
  final String? clinicName;
  const AssistantPermissions({
    this.viewAppointments = true,
    this.manageAppointments = true,
    this.manageWaitingList = true,
    this.viewMedicalRecords = false,
    this.editClinicSettings = false,
    this.clinicId,
    this.clinicName
  });

  factory AssistantPermissions.fromJson(
      Map<String, dynamic> json) {
    return AssistantPermissions(
      viewAppointments: json['viewAppointments'] ?? true,
      manageAppointments: json['manageAppointments'] ?? true,
      manageWaitingList: json['manageWaitingList'] ?? true,
      viewMedicalRecords: json['viewMedicalRecords'] ?? false,
      editClinicSettings: json['editClinicSettings'] ?? false,
      clinicId: json['clinicId'],
      clinicName: json['clinicName'],
    );
  }

  Map<String, dynamic> toJson() => {
    'viewAppointments': viewAppointments,
    'manageAppointments': manageAppointments,
    'manageWaitingList': manageWaitingList,
    'viewMedicalRecords': viewMedicalRecords,
    'editClinicSettings': editClinicSettings,
    if (clinicId != null) 'clinicId': clinicId,
    if (clinicName != null) 'clinicName': clinicName,
  };
}

class QueueModel {
  final String id;
  final String doctorId;
  final String date;
  final String patientName;
  final String patientPhone;
  final String? appointmentId;
  final String status; // waiting|in_consultation|done|absent
  final int orderNumber;
  final bool isManual;
  final String? clinicId;
  final String? clinicName;
  final DateTime createdAt;

  QueueModel({
    required this.id,
    required this.doctorId,
    required this.date,
    required this.patientName,
    required this.patientPhone,
    this.appointmentId,
    required this.status,
    required this.orderNumber,
    required this.isManual,
    this.clinicId,
    this.clinicName,
    required this.createdAt,
  });

  factory QueueModel.fromJson(
      Map<String, dynamic> json, String id) {
    return QueueModel(
      id: id,
      doctorId: json['doctorId'] ?? '',
      date: json['date'] ?? '',
      patientName: json['patientName'] ?? '',
      patientPhone: json['patientPhone'] ?? '',
      appointmentId: json['appointmentId'],
      status: json['status'] ?? 'waiting',
      orderNumber: json['orderNumber'] ?? 0,
      isManual: json['isManual'] ?? false,
      clinicId: json['clinicId'],
      clinicName: json['clinicName'],
      createdAt: (json['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toJson() => {
    'doctorId': doctorId,
    'date': date,
    'patientName': patientName,
    'patientPhone': patientPhone,
    'appointmentId': appointmentId,
    'status': status,
    'orderNumber': orderNumber,
    'isManual': isManual,
    if (clinicId != null) 'clinicId': clinicId,
    if (clinicName != null) 'clinicName': clinicName,
    'createdAt': Timestamp.fromDate(createdAt),
  };

  String get statusAr => {
    'waiting': 'في الانتظار',
    'in_consultation': 'يُكشف عليه الآن',
    'done': 'انتهى',
    'absent': 'لم يحضر',
  }[status] ?? status;

  Color get statusColor => {
    'waiting': Colors.orange,
    'in_consultation': Colors.blue,
    'done': Colors.green,
    'absent': Colors.red,
  }[status] ?? Colors.grey;

  IconData get statusIcon => {
    'waiting': Icons.access_time,
    'in_consultation': Icons.medical_services_outlined,
    'done': Icons.check_circle_outline,
    'absent': Icons.cancel_outlined,
  }[status] ?? Icons.help_outline;
}