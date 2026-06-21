import 'package:cloud_firestore/cloud_firestore.dart';

class FamilyMemberModel {
  final String id;
  final String name;
  final String relation;
  final DateTime birthDate;
  final String gender;
  final String bloodType;
  // ← Medical Info جديد
  final List<String> chronicDiseases;
  final List<String> drugAllergies;
  final List<String> permanentMeds;

  FamilyMemberModel({
    required this.id,
    required this.name,
    required this.relation,
    required this.birthDate,
    required this.gender,
    required this.bloodType,
    this.chronicDiseases = const [],
    this.drugAllergies = const [],
    this.permanentMeds = const [],
  });

  String get age {
    final today = DateTime.now();
    int totalMonths = (today.year - birthDate.year) * 12
        + today.month - birthDate.month;
    if (today.day < birthDate.day) totalMonths--;
    if (totalMonths < 0) totalMonths = 0;

    if (totalMonths < 24) {
      if (totalMonths == 0) return 'أقل من شهر';
      if (totalMonths == 1) return 'شهر واحد';
      if (totalMonths == 2) return 'شهران';
      return '$totalMonths شهر';
    }
    final years = totalMonths ~/ 12;
    return '$years سنة';
  }

  factory FamilyMemberModel.fromJson(
      Map<String, dynamic> json, String id) {
    return FamilyMemberModel(
      id: id,
      name: json['name'] ?? '',
      relation: json['relation'] ?? '',
      birthDate: (json['birthDate'] as Timestamp).toDate(),
      gender: json['gender'] ?? '',
      bloodType: json['bloodType'] ?? '',
      chronicDiseases: List<String>.from(
          json['chronicDiseases'] ?? []),
      drugAllergies: List<String>.from(
          json['drugAllergies'] ?? []),
      permanentMeds: List<String>.from(
          json['permanentMeds'] ?? []),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'relation': relation,
      'birthDate': Timestamp.fromDate(birthDate),
      'gender': gender,
      'bloodType': bloodType,
      'chronicDiseases': chronicDiseases,
      'drugAllergies': drugAllergies,
      'permanentMeds': permanentMeds,
    };
  }
}