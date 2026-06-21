import 'package:cloud_firestore/cloud_firestore.dart';

class RecordModel {
  final String id;
  final String patientId;
  final String patientName;
  final String doctorId;
  final String doctorName;
  final String doctorSpecialization;
  final String diagnosis;
  final String notes;
  final String status;
  final DateTime date;
  final List<Map<String, dynamic>> medicines;
  // ← جديد
  final bool isFamilyMember;
  final String familyMemberId;

  RecordModel({
    required this.id,
    required this.patientId,
    required this.patientName,
    required this.doctorId,
    required this.doctorName,
    required this.doctorSpecialization,
    required this.diagnosis,
    required this.notes,
    required this.status,
    required this.date,
    required this.medicines,
    this.isFamilyMember = false,
    this.familyMemberId = '',
  });

  factory RecordModel.fromJson(
      Map<String, dynamic> json, String id) {
    return RecordModel(
      id: id,
      patientId: json['patientId'] ?? '',
      patientName: json['patientName'] ?? '',
      doctorId: json['doctorId'] ?? '',
      doctorName: json['doctorName'] ?? '',
      doctorSpecialization: json['doctorSpecialization'] ?? '',
      diagnosis: json['diagnosis'] ?? '',
      notes: json['notes'] ?? '',
      status: json['status'] ?? '',
      date: (json['date'] as Timestamp).toDate(),
      medicines: List<Map<String, dynamic>>.from(
          json['medicines'] ?? []),
      isFamilyMember: json['isFamilyMember'] ?? false,
      familyMemberId: json['familyMemberId'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'patientId': patientId,
      'patientName': patientName,
      'doctorId': doctorId,
      'doctorName': doctorName,
      'doctorSpecialization': doctorSpecialization,
      'diagnosis': diagnosis,
      'notes': notes,
      'status': status,
      'date': Timestamp.fromDate(date),
      'medicines': medicines,
      'isFamilyMember': isFamilyMember,
      'familyMemberId': familyMemberId,
    };
  }
}