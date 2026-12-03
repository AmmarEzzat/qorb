import 'package:cloud_firestore/cloud_firestore.dart';

class DiabeticChartEntry {
  final String id;
  final String date;
  final String time;
  final String capillaryBloodSugar; // CBS (mg/dL)
  final String urinalysisGlucose;
  final String urinalysisKetone;
  final String insulin;
  final String oralHypoglycemic;
  final String remarks;
  final String nurseSignature;

  DiabeticChartEntry({
    required this.id,
    required this.date,
    required this.time,
    required this.capillaryBloodSugar,
    required this.urinalysisGlucose,
    required this.urinalysisKetone,
    required this.insulin,
    required this.oralHypoglycemic,
    required this.remarks,
    required this.nurseSignature,
  });

  factory DiabeticChartEntry.fromJson(Map<String, dynamic> json) {
    return DiabeticChartEntry(
      id: json['id'] ?? '',
      date: json['date'] ?? '',
      time: json['time'] ?? '',
      capillaryBloodSugar: json['capillaryBloodSugar'] ?? '',
      urinalysisGlucose: json['urinalysisGlucose'] ?? '',
      urinalysisKetone: json['urinalysisKetone'] ?? '',
      insulin: json['insulin'] ?? '',
      oralHypoglycemic: json['oralHypoglycemic'] ?? '',
      remarks: json['remarks'] ?? '',
      nurseSignature: json['nurseSignature'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'date': date,
      'time': time,
      'capillaryBloodSugar': capillaryBloodSugar,
      'urinalysisGlucose': urinalysisGlucose,
      'urinalysisKetone': urinalysisKetone,
      'insulin': insulin,
      'oralHypoglycemic': oralHypoglycemic,
      'remarks': remarks,
      'nurseSignature': nurseSignature,
    };
  }

  DiabeticChartEntry copyWith({
    String? id,
    String? date,
    String? time,
    String? capillaryBloodSugar,
    String? urinalysisGlucose,
    String? urinalysisKetone,
    String? insulin,
    String? oralHypoglycemic,
    String? remarks,
    String? nurseSignature,
  }) {
    return DiabeticChartEntry(
      id: id ?? this.id,
      date: date ?? this.date,
      time: time ?? this.time,
      capillaryBloodSugar: capillaryBloodSugar ?? this.capillaryBloodSugar,
      urinalysisGlucose: urinalysisGlucose ?? this.urinalysisGlucose,
      urinalysisKetone: urinalysisKetone ?? this.urinalysisKetone,
      insulin: insulin ?? this.insulin,
      oralHypoglycemic: oralHypoglycemic ?? this.oralHypoglycemic,
      remarks: remarks ?? this.remarks,
      nurseSignature: nurseSignature ?? this.nurseSignature,
    );
  }

  // Smart assessment of Capillary Blood Sugar level
  String get cbsCategory {
    final val = double.tryParse(capillaryBloodSugar.trim());
    if (val == null) return 'unknown';
    if (val < 70) return 'hypo'; // Low / Hypoglycemia
    if (val <= 140) return 'normal'; // Normal
    if (val <= 200) return 'elevated'; // Elevated / Target
    return 'hyper'; // High / Hyperglycemia
  }
}

class DiabeticChartModel {
  final String id;
  final String patientId;
  final String patientName;
  final String mrn;
  final String doctorId;
  final String doctorName;
  final String doctorSpecialization;
  final String assistantId;
  final String diagnosis;
  final DateTime createdAt;
  final List<DiabeticChartEntry> entries;
  final bool deletedByDoctor;
  final bool deletedByPatient;

  DiabeticChartModel({
    required this.id,
    required this.patientId,
    required this.patientName,
    required this.mrn,
    required this.doctorId,
    required this.doctorName,
    this.doctorSpecialization = '',
    this.assistantId = '',
    required this.diagnosis,
    required this.createdAt,
    required this.entries,
    this.deletedByDoctor = false,
    this.deletedByPatient = false,
  });

  factory DiabeticChartModel.fromJson(Map<String, dynamic> json, String id) {
    return DiabeticChartModel(
      id: id,
      patientId: json['patientId'] ?? '',
      patientName: json['patientName'] ?? '',
      mrn: json['mrn'] ?? '',
      doctorId: json['doctorId'] ?? '',
      doctorName: json['doctorName'] ?? '',
      doctorSpecialization: json['doctorSpecialization'] ?? '',
      assistantId: json['assistantId'] ?? '',
      diagnosis: json['diagnosis'] ?? '',
      createdAt: (json['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      entries: (json['entries'] as List<dynamic>?)
              ?.map((e) => DiabeticChartEntry.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      deletedByDoctor: json['deletedByDoctor'] ?? false,
      deletedByPatient: json['deletedByPatient'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'patientId': patientId,
      'patientName': patientName,
      'mrn': mrn,
      'doctorId': doctorId,
      'doctorName': doctorName,
      'doctorSpecialization': doctorSpecialization,
      'assistantId': assistantId,
      'diagnosis': diagnosis,
      'createdAt': Timestamp.fromDate(createdAt),
      'entries': entries.map((e) => e.toJson()).toList(),
      'deletedByDoctor': deletedByDoctor,
      'deletedByPatient': deletedByPatient,
    };
  }
}
