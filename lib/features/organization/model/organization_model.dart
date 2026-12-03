// lib/features/organization/model/organization_models.dart
//
// موديلات نظام المؤسسات الطبية (Organization / Branch / Clinic /
// DoctorClinicAssignment / OrganizationInvitation).
// نفس أسلوب باقي موديلات المشروع (fromJson/toJson صريحة، من غير code-gen).

import 'package:cloud_firestore/cloud_firestore.dart';

class OrganizationModel {
  final String id;
  final String name;
  final String adminUid;
  final DateTime? createdAt;

  final bool? isApproved;
  final bool? isActive;
  final bool? subscriptionActive;
  final DateTime? subscriptionEndDate;
  final String? applicationStatus; // 'pending' | 'approved' | 'rejected' | 'suspended'
  final String? rejectionReason;
  final String? orgType;
  final String? phone;
  final String? address;
  final String? responsiblePerson;
  final int? estimatedDoctorsCount;
  final String? verificationDocUrl;

  OrganizationModel({
    required this.id,
    required this.name,
    required this.adminUid,
    this.createdAt,
    this.isApproved,
    this.isActive,
    this.subscriptionActive,
    this.subscriptionEndDate,
    this.applicationStatus,
    this.rejectionReason,
    this.orgType,
    this.phone,
    this.address,
    this.responsiblePerson,
    this.estimatedDoctorsCount,
    this.verificationDocUrl,
  });

  factory OrganizationModel.fromJson(Map<String, dynamic> json, String id) {
    return OrganizationModel(
      id: id,
      name: json['name'] ?? '',
      adminUid: json['adminUid'] ?? '',
      createdAt: (json['createdAt'] as Timestamp?)?.toDate(),
      isApproved: json['isApproved'],
      isActive: json['isActive'],
      subscriptionActive: json['subscriptionActive'],
      subscriptionEndDate: json['subscriptionEndDate'] != null
          ? (json['subscriptionEndDate'] as Timestamp).toDate()
          : null,
      applicationStatus: json['applicationStatus'],
      rejectionReason: json['rejectionReason'],
      orgType: json['orgType'],
      phone: json['phone'],
      address: json['address'],
      responsiblePerson: json['responsiblePerson'],
      estimatedDoctorsCount: json['estimatedDoctorsCount'],
      verificationDocUrl: json['verificationDocUrl'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'adminUid': adminUid,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : Timestamp.now(),
      'isApproved': isApproved,
      'isActive': isActive,
      'subscriptionActive': subscriptionActive,
      'subscriptionEndDate': subscriptionEndDate != null
          ? Timestamp.fromDate(subscriptionEndDate!)
          : null,
      'applicationStatus': applicationStatus,
      'rejectionReason': rejectionReason,
      'orgType': orgType,
      'phone': phone,
      'address': address,
      'responsiblePerson': responsiblePerson,
      'estimatedDoctorsCount': estimatedDoctorsCount,
      'verificationDocUrl': verificationDocUrl,
    };
  }
}

class BranchModel {
  final String id;
  final String organizationId;
  final String name;
  final String address;
  final DateTime? createdAt;

  BranchModel({
    required this.id,
    required this.organizationId,
    required this.name,
    required this.address,
    this.createdAt,
  });

  factory BranchModel.fromJson(Map<String, dynamic> json, String id) {
    return BranchModel(
      id: id,
      organizationId: json['organizationId'] ?? '',
      name: json['name'] ?? '',
      address: json['address'] ?? '',
      createdAt: (json['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'organizationId': organizationId,
      'name': name,
      'address': address,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : Timestamp.now(),
    };
  }
}

class ClinicServiceModel {
  final String name;
  final double price;

  ClinicServiceModel({required this.name, required this.price});

  factory ClinicServiceModel.fromJson(Map<String, dynamic> json) {
    return ClinicServiceModel(
      name: json['name'] ?? '',
      price: (json['price'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {'name': name, 'price': price};
}

class ClinicModel {
  final String id;
  final String organizationId;
  final String branchId;
  final String specialtyName;
  final List<ClinicServiceModel> services;
  final DateTime? createdAt;

  ClinicModel({
    required this.id,
    required this.organizationId,
    required this.branchId,
    required this.specialtyName,
    this.services = const [],
    this.createdAt,
  });

  factory ClinicModel.fromJson(Map<String, dynamic> json, String id) {
    return ClinicModel(
      id: id,
      organizationId: json['organizationId'] ?? '',
      branchId: json['branchId'] ?? '',
      specialtyName: json['specialtyName'] ?? '',
      services: (json['services'] as List<dynamic>? ?? [])
          .map((e) => ClinicServiceModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      createdAt: (json['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'organizationId': organizationId,
      'branchId': branchId,
      'specialtyName': specialtyName,
      'services': services.map((s) => s.toJson()).toList(),
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : Timestamp.now(),
    };
  }
}

// حالة ارتباط الدكتور بالعيادة — دي اللي فيها الجدول والسعر
// الخاصين بالدكتور ده في العيادة دي تحديدًا (مش في بروفايله العام).
class DoctorClinicAssignmentModel {
  final String id;
  final String doctorId;
  final String doctorName; // مُكرر لتسهيل العرض بدون join إضافي
  final String clinicId;
  final String clinicName;
  final String branchId;
  final String branchName;
  final String organizationId;
  final List<String> workingDays; // ["SAT","MON","WED"]
  final String startTime; // "17:00"
  final String endTime; // "21:00"
  final int appointmentDuration; // بالدقايق — كانت ناقصة، محتاجينها لتوليد المواعيد
  final double consultationFee;
  final double followUpFee;
  final String status; // pending | accepted | declined
  final bool isActive;
  final DateTime? createdAt;

  DoctorClinicAssignmentModel({
    required this.id,
    required this.doctorId,
    required this.doctorName,
    required this.clinicId,
    required this.clinicName,
    required this.branchId,
    required this.branchName,
    required this.organizationId,
    this.workingDays = const [],
    this.startTime = '',
    this.endTime = '',
    this.appointmentDuration = 30,
    this.consultationFee = 0,
    this.followUpFee = 0,
    this.status = 'pending',
    this.isActive = false,
    this.createdAt,
  });

  factory DoctorClinicAssignmentModel.fromJson(
      Map<String, dynamic> json, String id) {
    return DoctorClinicAssignmentModel(
      id: id,
      doctorId: json['doctorId'] ?? '',
      doctorName: json['doctorName'] ?? '',
      clinicId: json['clinicId'] ?? '',
      clinicName: json['clinicName'] ?? '',
      branchId: json['branchId'] ?? '',
      branchName: json['branchName'] ?? '',
      organizationId: json['organizationId'] ?? '',
      workingDays: List<String>.from(json['workingDays'] ?? []),
      startTime: json['startTime'] ?? '',
      endTime: json['endTime'] ?? '',
      appointmentDuration: json['appointmentDuration'] ?? 30,
      consultationFee: (json['consultationFee'] ?? 0).toDouble(),
      followUpFee: (json['followUpFee'] ?? 0).toDouble(),
      status: json['status'] ?? 'pending',
      isActive: json['isActive'] ?? false,
      createdAt: (json['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'doctorId': doctorId,
      'doctorName': doctorName,
      'clinicId': clinicId,
      'clinicName': clinicName,
      'branchId': branchId,
      'branchName': branchName,
      'organizationId': organizationId,
      'workingDays': workingDays,
      'startTime': startTime,
      'endTime': endTime,
      'appointmentDuration': appointmentDuration,
      'consultationFee': consultationFee,
      'followUpFee': followUpFee,
      'status': status,
      'isActive': isActive,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : Timestamp.now(),
    };
  }
}

// دعوة من مؤسسة لدكتور — منفصلة تمامًا عن collection "invitations"
// الموجود بالفعل والخاص بدعوات الأسيستنت-للدكتور، عشان محصلش تعارض.
class OrganizationInvitationModel {
  final String id;
  final String organizationId;
  final String organizationName;
  final String clinicId;
  final String clinicName;
  final String branchId;
  final String branchName;
  final String targetEmail;
  final String? targetUid;
  final String status; // pending | accepted | declined
  final String invitedBy;
  final DateTime? createdAt;

  // شروط الشغل اللي بتحددها المؤسسة
  final double consultationFee;
  final double followUpFee;
  final List<String> workingDays; // ['SAT','MON',...]
  final String startTime;
  final String endTime;
  final int appointmentDuration;

  OrganizationInvitationModel({
    required this.id,
    required this.organizationId,
    required this.organizationName,
    required this.clinicId,
    required this.clinicName,
    required this.branchId,
    required this.branchName,
    required this.targetEmail,
    this.targetUid,
    this.status = 'pending',
    required this.invitedBy,
    this.createdAt,
    this.consultationFee = 0,
    this.followUpFee = 0,
    this.workingDays = const [],
    this.startTime = '',
    this.endTime = '',
    this.appointmentDuration = 30,
  });

  factory OrganizationInvitationModel.fromJson(
      Map<String, dynamic> json, String id) {
    return OrganizationInvitationModel(
      id: id,
      organizationId: json['organizationId'] ?? '',
      organizationName: json['organizationName'] ?? '',
      clinicId: json['clinicId'] ?? '',
      clinicName: json['clinicName'] ?? '',
      branchId: json['branchId'] ?? '',
      branchName: json['branchName'] ?? '',
      targetEmail: json['targetEmail'] ?? '',
      targetUid: json['targetUid'],
      status: json['status'] ?? 'pending',
      invitedBy: json['invitedBy'] ?? '',
      createdAt: (json['createdAt'] as Timestamp?)?.toDate(),
      consultationFee: ((json['consultationFee'] ?? 0) as num).toDouble(),
      followUpFee: ((json['followUpFee'] ?? 0) as num).toDouble(),
      workingDays: List<String>.from(json['workingDays'] ?? const []),
      startTime: (json['startTime'] ?? '').toString(),
      endTime: (json['endTime'] ?? '').toString(),
      appointmentDuration: (json['appointmentDuration'] ?? 30) as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'organizationId': organizationId,
      'organizationName': organizationName,
      'clinicId': clinicId,
      'clinicName': clinicName,
      'branchId': branchId,
      'branchName': branchName,
      'targetEmail': targetEmail,
      'targetUid': targetUid,
      'status': status,
      'invitedBy': invitedBy,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : Timestamp.now(),
      'consultationFee': consultationFee,
      'followUpFee': followUpFee,
      'workingDays': workingDays,
      'startTime': startTime,
      'endTime': endTime,
      'appointmentDuration': appointmentDuration,
    };
  }
}