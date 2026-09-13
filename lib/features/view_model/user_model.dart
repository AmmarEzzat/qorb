import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String? name;
  final String? email;
  final String role;
  final String? specialization;
  final String? username;
  final String? photoUrl;
  final DateTime? birthDate;
  final String? clinicAddress;
  final double? consultationPrice;
  final double rating;
  final int ratingCount;
  final String? licenseNumber;
  final bool? isVerified;
  final String? summary;
  final String? phone;
  final String? linkedDoctorId;
  final String? linkedDoctorName;
  final List<String> subSpecializations;
  final bool profileCompleted;
  final String? organizationId; // ← جديد: لحساب organization_admin ولاحقًا الدكتور المؤسسي
  /// دكاترة المؤسسة فقط = false؛ المستقلون = true (أو null للحسابات القديمة)
  final bool? listedInDoctorSearch;
  UserModel({
    required this.uid,
    this.name,
    this.email,

    required this.role,
    this.specialization,
    this.username,
    this.photoUrl,
    this.birthDate,
    this.clinicAddress,
    this.consultationPrice,
    this.rating = 0.0,
    this.ratingCount = 0,
    this.licenseNumber,
    this.isVerified,
    this.summary,
    this.phone,
    this.profileCompleted = false,
    this.organizationId,
    this.listedInDoctorSearch,
    required this.linkedDoctorId,
    required this.linkedDoctorName,
    this.subSpecializations = const [],
  });

  factory UserModel.fromJson(Map<String, dynamic> json, String uid) {
    return UserModel(
      uid: uid,
      name: json['name'],
      email: json['email'],
      role: json['role'] ?? '',
      linkedDoctorId: json['linkedDoctorId'],
      linkedDoctorName: json['linkedDoctorName'],
      specialization: json['specialization'],
      username: json['username'],
      photoUrl: json['photoUrl'],
      profileCompleted: json['profileCompleted'] ?? false,
      organizationId: json['organizationId'],
      listedInDoctorSearch: json['listedInDoctorSearch'],
      birthDate: json['birthDate'] != null
          ? (json['birthDate'] as Timestamp).toDate()
          : null,
      clinicAddress: json['clinicAddress'],
      consultationPrice:
      (json['consultationPrice'] ?? 0).toDouble(),
      rating: (json['rating'] ?? 0.0).toDouble(),
      ratingCount: json['ratingCount'] ?? 0,
      licenseNumber: json['licenseNumber'],
      isVerified: json['isVerified'],
      summary: json['summary'],
      phone: json['phone'],
      subSpecializations: List<String>.from(
          json['subSpecializations'] ?? []),
    );
  }

  // ← ضيف toJson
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
      'profileCompleted': profileCompleted,
      'organizationId': organizationId,
      'listedInDoctorSearch': listedInDoctorSearch,
      'clinicAddress': clinicAddress,
      'consultationPrice': consultationPrice,
      'rating': rating,
      'ratingCount': ratingCount,
      'licenseNumber': licenseNumber,
      'isVerified': isVerified,
      'summary': summary,
      'phone': phone,
      'linkedDoctorId': linkedDoctorId,
      'linkedDoctorName': linkedDoctorName,
      'subSpecializations': subSpecializations,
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
    String? clinicAddress,
    double? consultationPrice,
    double? rating,
    int? ratingCount,
    String? licenseNumber,
    bool? isVerified,
    String? summary,
    String? phone,
    String? linkedDoctorId,
    String? linkedDoctorName,
    List<String>? subSpecializations,
    bool? profileCompleted,
    String? organizationId,
    bool? listedInDoctorSearch,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      profileCompleted: profileCompleted ?? this.profileCompleted,
      organizationId: organizationId ?? this.organizationId,
      listedInDoctorSearch: listedInDoctorSearch ?? this.listedInDoctorSearch,
      specialization: specialization ?? this.specialization,
      username: username ?? this.username,
      photoUrl: photoUrl ?? this.photoUrl,
      birthDate: birthDate ?? this.birthDate,
      clinicAddress: clinicAddress ?? this.clinicAddress,
      consultationPrice: consultationPrice ?? this.consultationPrice,
      rating: rating ?? this.rating,
      ratingCount: ratingCount ?? this.ratingCount,
      licenseNumber: licenseNumber ?? this.licenseNumber,
      isVerified: isVerified ?? this.isVerified,
      summary: summary ?? this.summary,
      phone: phone ?? this.phone,
      linkedDoctorId: linkedDoctorId ?? this.linkedDoctorId,
      linkedDoctorName: linkedDoctorName ?? this.linkedDoctorName,
      subSpecializations: subSpecializations ?? this.subSpecializations,
    );
  }

  String get age {
    if (birthDate == null) return '';
    final today = DateTime.now();
    int months = (today.year - birthDate!.year) * 12
        + today.month - birthDate!.month;
    if (today.day < birthDate!.day) months--;
    if (months < 0) months = 0;
    if (months < 24) {
      if (months == 0) return 'أقل من شهر';
      if (months == 1) return 'شهر واحد';
      if (months == 2) return 'شهران';
      return '$months شهر';
    }
    final years = months ~/ 12;
    if (years == 1) return 'سنة واحدة';
    if (years == 2) return 'سنتان';
    return '$years سنة';

  }
}