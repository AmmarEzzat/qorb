import 'package:cloud_firestore/cloud_firestore.dart';

class PreExamSummaryModel {
  final List<String> symptoms;
  final String duration;
  final String severity; // 'خفيف' | 'متوسط' | 'شديد' or 'mild' | 'moderate' | 'severe'
  final String? chronicDiseases;
  final String? medications;
  final String? additionalNotes;
  final DateTime createdAt;

  PreExamSummaryModel({
    required this.symptoms,
    required this.duration,
    required this.severity,
    this.chronicDiseases,
    this.medications,
    this.additionalNotes,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory PreExamSummaryModel.fromJson(Map<String, dynamic> json) {
    return PreExamSummaryModel(
      symptoms: (json['symptoms'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      duration: json['duration'] ?? '',
      severity: json['severity'] ?? 'متوسط',
      chronicDiseases: json['chronicDiseases'],
      medications: json['medications'],
      additionalNotes: json['additionalNotes'],
      createdAt: (json['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'symptoms': symptoms,
        'duration': duration,
        'severity': severity,
        'chronicDiseases': chronicDiseases ?? '',
        'medications': medications ?? '',
        'additionalNotes': additionalNotes ?? '',
        'createdAt': Timestamp.fromDate(createdAt),
      };

  bool get isEmpty =>
      symptoms.isEmpty &&
      duration.isEmpty &&
      (additionalNotes == null || additionalNotes!.isEmpty);

  bool get isNotEmpty => !isEmpty;
}
