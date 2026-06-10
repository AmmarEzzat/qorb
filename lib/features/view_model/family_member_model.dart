// lib/features/family/model/family_member_model.dart

import 'package:cloud_firestore/cloud_firestore.dart';

class FamilyMemberModel {
  final String id;
  final String name;
  final String relation; // son, daughter, wife, husband, mother, father
  final DateTime birthDate;
  final String gender;
  final String bloodType;

  FamilyMemberModel({
    required this.id,
    required this.name,
    required this.relation,
    required this.birthDate,
    required this.gender,
    required this.bloodType,
  });

  int get age {
    final today = DateTime.now();
    int age = today.year - birthDate.year;
    if (today.month < birthDate.month ||
        (today.month == birthDate.month && today.day < birthDate.day)) {
      age--;
    }
    return age;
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
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'relation': relation,
      'birthDate': Timestamp.fromDate(birthDate),
      'gender': gender,
      'bloodType': bloodType,
    };
  }
}