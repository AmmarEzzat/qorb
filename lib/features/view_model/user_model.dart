import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String role;
  final String? specialization;
  final String? username;
  final String? photoUrl;
  final DateTime? birthDate;
  final String? licenseNumber;
  final bool? isVerified;
  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.specialization,
    this.username,
    this.photoUrl,
    this.birthDate, this.licenseNumber, this.isVerified,
  });

  // حساب العمر تلقائيًا
  String get age {
    if (birthDate == null) return '';

    final today = DateTime.now();

    int age = today.year - birthDate!.year;

    if (today.month < birthDate!.month ||
        (today.month == birthDate!.month &&
            today.day < birthDate!.day)) {
      age--;
    }

    return age.toString();
  }

  factory UserModel.fromJson(
      Map<String, dynamic> json,
      String uid,
      ) {
    return UserModel(
      licenseNumber: json['licenseNumber'],
      isVerified: json['isVerified'] ?? false,
      uid: uid,
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      role: json['role'] ?? '',
      specialization: json['specialization'],
      username: json['username'],
      photoUrl: json['photoUrl'],

      // لو Firestore مخزنها Timestamp
      birthDate: json['birthDate'] != null
          ? (json['birthDate'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'email': email,
      'role': role,
      'specialization': specialization,
      'username': username,
      'photoUrl': photoUrl,
      'birthDate': birthDate != null
          ? Timestamp.fromDate(birthDate!)
          : null,
    };
  }

  UserModel copyWith({
    String? uid,
    String? name,
    String? email,
    String? role,
    String? specialization,
    String? username,
    String? photoUrl,
    DateTime? birthDate,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      specialization: specialization ?? this.specialization,
      username: username ?? this.username,
      photoUrl: photoUrl ?? this.photoUrl,
      birthDate: birthDate ?? this.birthDate,
    );
  }
}