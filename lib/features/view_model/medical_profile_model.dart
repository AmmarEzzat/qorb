// lib/features/medical_profile/model/medical_profile_model.dart

class MedicalProfileModel {
  final String patientId;
  final String gender;
  final String bloodType;
  final double height;
  final double weight;
  final String emergencyPhone;
  final List<String> chronicDiseases;
  final List<String> drugAllergies;
  final List<String> surgeries;
  final List<String> permanentMeds;

  MedicalProfileModel({
    required this.patientId,
    required this.gender,
    required this.bloodType,
    required this.height,
    required this.weight,
    required this.emergencyPhone,
    required this.chronicDiseases,
    required this.drugAllergies,
    required this.surgeries,
    required this.permanentMeds,
  });

  factory MedicalProfileModel.fromJson(Map<String, dynamic> json) {
    return MedicalProfileModel(
      patientId: json['patientId'] ?? '',
      gender: json['gender'] ?? '',
      bloodType: json['bloodType'] ?? '',
      height: (json['height'] ?? 0).toDouble(),
      weight: (json['weight'] ?? 0).toDouble(),
      emergencyPhone: json['emergencyPhone'] ?? '',
      chronicDiseases: List<String>.from(json['chronicDiseases'] ?? []),
      drugAllergies: List<String>.from(json['drugAllergies'] ?? []),
      surgeries: List<String>.from(json['surgeries'] ?? []),
      permanentMeds: List<String>.from(json['permanentMeds'] ?? []),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'patientId': patientId,
      'gender': gender,
      'bloodType': bloodType,
      'height': height,
      'weight': weight,
      'emergencyPhone': emergencyPhone,
      'chronicDiseases': chronicDiseases,
      'drugAllergies': drugAllergies,
      'surgeries': surgeries,
      'permanentMeds': permanentMeds,
    };
  }
}