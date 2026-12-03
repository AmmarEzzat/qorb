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

  // Additional Fields
  final bool isFamilyMember;
  final String familyMemberId;
  final List<String> testResultUrls;
  final List<String> scanResultUrls;
  final List<String> requiredTests;
  final List<String> requiredScans;
  final bool hasWoundCare;
  final int woundChangeDays;
  final String woundCareInstructions;
  final bool hasFollowUp;
  final DateTime? followUpDate;
  final int followUpDays;
  final String followUpNotes;

  // Independent Deletion
  final bool deletedByDoctor;
  final bool deletedByPatient;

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
    this.testResultUrls = const [],
    this.scanResultUrls = const [],
    this.requiredTests = const [],
    this.requiredScans = const [],
    this.hasWoundCare = false,
    this.woundChangeDays = 0,
    this.woundCareInstructions = '',
    this.hasFollowUp = false,
    this.followUpDate,
    this.followUpDays = 0,
    this.followUpNotes = '',
    this.deletedByDoctor = false,
    this.deletedByPatient = false,
  });

  factory RecordModel.fromJson(Map<String, dynamic> json, String id) {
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
      date: (json['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      medicines: List<Map<String, dynamic>>.from(json['medicines'] ?? []),
      isFamilyMember: json['isFamilyMember'] ?? false,
      familyMemberId: json['familyMemberId'] ?? '',
      testResultUrls: List<String>.from(json['testResultUrls'] ?? []),
      scanResultUrls: List<String>.from(json['scanResultUrls'] ?? []),
      requiredTests: List<String>.from(json['requiredTests'] ?? []),
      requiredScans: List<String>.from(json['requiredScans'] ?? []),
      hasWoundCare: json['hasWoundCare'] ?? false,
      woundChangeDays: json['woundChangeDays'] ?? 0,
      woundCareInstructions: json['woundCareInstructions'] ?? '',
      hasFollowUp: json['hasFollowUp'] ?? false,
      followUpDate: (json['followUpDate'] as Timestamp?)?.toDate(),
      followUpDays: json['followUpDays'] ?? 0,
      followUpNotes: json['followUpNotes'] ?? '',
      deletedByDoctor: json['deletedByDoctor'] ?? false,
      deletedByPatient: json['deletedByPatient'] ?? false,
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
      'testResultUrls': testResultUrls,
      'scanResultUrls': scanResultUrls,
      'requiredTests': requiredTests,
      'requiredScans': requiredScans,
      'hasWoundCare': hasWoundCare,
      'woundChangeDays': woundChangeDays,
      'woundCareInstructions': woundCareInstructions,
      'hasFollowUp': hasFollowUp,
      'followUpDate': followUpDate != null ? Timestamp.fromDate(followUpDate!) : null,
      'followUpDays': followUpDays,
      'followUpNotes': followUpNotes,
      'deletedByDoctor': deletedByDoctor,
      'deletedByPatient': deletedByPatient,
    };
  }
}
